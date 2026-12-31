import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import '../data/word_packs.dart';

class _HostClient {
  _HostClient({
    required this.id,
    required this.name,
    required this.avatarIndex,
    required this.colorHex,
    required this.title,
    required this.ws,
  });

  final String id;
  final String name;
  final int avatarIndex;
  final String colorHex;
  final String title;
  final WebSocket ws;
  int score = 0;
  int coins = 60;
  int streak = 0;
  bool guessed = false;
  bool shielded = false;
}

class LocalHostServer {
  static final LocalHostServer instance = LocalHostServer._();
  LocalHostServer._();

  HttpServer? _server;
  int port = 8787;
  String roomCode = '';
  String roomName = 'SketchChaos LAN';
  String hostId = '';
  String mode = 'classic';
  List<String> packIds = ['classic'];
  List<String> customWords = [];
  int totalRounds = 3;
  int roundDuration = 75;
  String phase = 'lobby';
  int roundNumber = 1;
  int turnIndex = 0;
  String? drawerId;
  int timeLeft = 0;
  String currentWord = '';
  List<String> wordChoices = [];
  final Set<int> revealed = {};
  final List<Map<String, dynamic>> strokes = [];
  final Map<String, _HostClient> players = {};
  Timer? _tickTimer;
  Timer? _phaseTimer;
  final _rng = Random();

  bool get isRunning => _server != null;

  String _makeCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(4, (_) => chars[_rng.nextInt(chars.length)]).join();
  }

  Future<bool> start({
    int port = 8787,
    String mode = 'classic',
    List<String> packIds = const ['classic'],
    List<String> customWords = const [],
    int totalRounds = 3,
    int roundDuration = 75,
    String roomName = 'SketchChaos LAN',
  }) async {
    await stop();
    this.port = port;
    this.mode = mode;
    this.packIds = List<String>.from(packIds);
    this.customWords = List<String>.from(customWords);
    this.totalRounds = totalRounds;
    this.roundDuration = roundDuration;
    this.roomName = roomName;
    roomCode = _makeCode();
    phase = 'lobby';
    roundNumber = 1;
    turnIndex = 0;
    players.clear();
    strokes.clear();
    revealed.clear();

    try {
      _server = await HttpServer.bind(InternetAddress.anyIPv4, port, shared: true);
      _server!.listen(_handleRequest);
      return true;
    } catch (_) {
      // Fallback random free port if 8787 is busy
      try {
        _server = await HttpServer.bind(InternetAddress.anyIPv4, 0, shared: true);
        this.port = _server!.port;
        _server!.listen(_handleRequest);
        return true;
      } catch (_) {
        return false;
      }
    }
  }

  Future<void> stop() async {
    _tickTimer?.cancel();
    _phaseTimer?.cancel();
    _tickTimer = null;
    _phaseTimer = null;
    for (final p in players.values.toList()) {
      try {
        await p.ws.close();
      } catch (_) {}
    }
    players.clear();
    await _server?.close(force: true);
    _server = null;
  }

  void _handleRequest(HttpRequest req) async {
    if (WebSocketTransformer.isUpgradeRequest(req)) {
      try {
        final ws = await WebSocketTransformer.upgrade(req);
        _attachSocket(ws);
      } catch (_) {}
      return;
    }
    if (req.uri.path == '/health') {
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode({'ok': true, 'code': roomCode, 'players': players.length}));
      await req.response.close();
      return;
    }
    if (req.uri.path == '/rooms') {
      req.response.headers.contentType = ContentType.json;
      req.response.headers.add('Access-Control-Allow-Origin', '*');
      req.response.write(jsonEncode({
        'rooms': [
          {
            'code': roomCode,
            'name': roomName,
            'mode': mode,
            'playerCount': players.length,
            'maxPlayers': 12,
            'phase': phase,
          }
        ]
      }));
      await req.response.close();
      return;
    }
    req.response.headers.contentType = ContentType.html;
    req.response.write(_miniWebClientHtml.replaceAll('__ROOM_CODE__', roomCode));
    await req.response.close();
  }

  void _send(_HostClient client, Map<String, dynamic> msg) {
    try {
      if (client.ws.readyState == WebSocket.open) {
        client.ws.add(jsonEncode(msg));
      }
    } catch (_) {}
  }

  void _sendWs(WebSocket ws, Map<String, dynamic> msg) {
    try {
      if (ws.readyState == WebSocket.open) {
        ws.add(jsonEncode(msg));
      }
    } catch (_) {}
  }

  void _broadcast(Map<String, dynamic> msg, {String? excludeId}) {
    final raw = jsonEncode(msg);
    for (final p in players.values) {
      if (p.id != excludeId && p.ws.readyState == WebSocket.open) {
        try {
          p.ws.add(raw);
        } catch (_) {}
      }
    }
  }

  Map<String, dynamic> _serializeRoom() => {
        'code': roomCode,
        'name': roomName,
        'hostId': hostId,
        'isPublic': true,
        'mode': mode,
        'packIds': packIds,
        'totalRounds': totalRounds,
        'roundDuration': roundDuration,
        'phase': phase,
        'roundNumber': roundNumber,
        'drawerId': drawerId,
        'timeLeft': timeLeft,
        'wordLength': currentWord.length,
        'hintMask': currentWord.isNotEmpty ? maskWord(currentWord, revealed) : '',
        'players': players.values
            .map((p) => {
                  'id': p.id,
                  'name': p.name,
                  'avatarIndex': p.avatarIndex,
                  'colorHex': p.colorHex,
                  'score': p.score,
                  'coins': p.coins,
                  'streak': p.streak,
                  'guessed': p.guessed,
                  'shielded': p.shielded,
                  'title': p.title,
                })
            .toList(),
      };

  void _broadcastState() => _broadcast({'type': 'room_state', 'room': _serializeRoom()});

  void _attachSocket(WebSocket ws) {
    _HostClient? client;

    ws.listen((raw) {
      Map<String, dynamic> msg;
      try {
        msg = Map<String, dynamic>.from(jsonDecode(raw.toString()) as Map);
      } catch (_) {
        return;
      }

      final type = msg['type'];
      if (type == 'list_rooms') {
        _sendWs(ws, {
          'type': 'rooms_list',
          'rooms': [
            {
              'code': roomCode,
              'name': roomName,
              'mode': mode,
              'playerCount': players.length,
              'maxPlayers': 12,
              'phase': phase,
            }
          ]
        });
        return;
      }

      if (type == 'create_room' || type == 'join_room') {
        if (type == 'join_room') {
          final code = (msg['code'] ?? '').toString().toUpperCase().trim();
          if (code.isNotEmpty && code != roomCode) {
            _sendWs(ws, {'type': 'error', 'message': 'Room code mismatch. Try $roomCode'});
            return;
          }
        }
        final id = 'p_${_rng.nextInt(999999)}_${DateTime.now().millisecondsSinceEpoch % 1000}';
        client = _HostClient(
          id: id,
          name: (msg['name'] ?? 'Player').toString().trim(),
          avatarIndex: (msg['avatarIndex'] as num?)?.toInt() ?? 0,
          colorHex: (msg['colorHex'] ?? '#FF5C77').toString(),
          title: (msg['title'] ?? 'Sketcher').toString(),
          ws: ws,
        );
        if (players.isEmpty || type == 'create_room') {
          hostId = id;
        }
        players[id] = client!;
        _send(client!, {
          'type': 'joined',
          'playerId': id,
          'room': _serializeRoom(),
          'strokes': strokes,
        });
        _broadcast({'type': 'chat', 'system': true, 'text': '${client!.name} joined the canvas!'});
        _broadcastState();
        return;
      }

      if (client == null) return;
      final me = client!;

      if (type == 'start_game' && me.id == hostId) {
        for (final p in players.values) {
          p.score = 0;
          p.coins = 60;
          p.streak = 0;
          p.guessed = false;
          p.shielded = false;
        }
        roundNumber = 1;
        turnIndex = 0;
        _startNextTurn();
        return;
      }

      if (type == 'update_settings' && me.id == hostId) {
        if (msg['mode'] != null) mode = msg['mode'].toString();
        if (msg['packIds'] is List) {
          packIds = (msg['packIds'] as List).map((e) => e.toString()).toList();
        }
        if (msg['totalRounds'] != null) {
          totalRounds = (msg['totalRounds'] as num).toInt().clamp(1, 8);
        }
        if (msg['roundDuration'] != null) {
          roundDuration = (msg['roundDuration'] as num).toInt().clamp(30, 120);
        }
        _broadcastState();
        return;
      }

      if (type == 'choose_word' && me.id == drawerId && phase == 'choosing') {
        _beginDrawing((msg['word'] ?? 'rocket').toString());
        return;
      }

      if (type == 'stroke_add' && me.id == drawerId && phase == 'drawing') {
        final action = Map<String, dynamic>.from(msg['action'] as Map);
        strokes.add(action);
        _broadcast({'type': 'stroke_add', 'action': action}, excludeId: me.id);
        return;
      }

      if (type == 'stroke_update' && me.id == drawerId && phase == 'drawing') {
        final action = Map<String, dynamic>.from(msg['action'] as Map);
        final idx = strokes.indexWhere((s) => s['id'] == action['id']);
        if (idx >= 0) {
          strokes[idx] = action;
        } else {
          strokes.add(action);
        }
        _broadcast({'type': 'stroke_update', 'action': action}, excludeId: me.id);
        return;
      }

      if (type == 'canvas_undo' && me.id == drawerId) {
        if (strokes.isNotEmpty) strokes.removeLast();
        _broadcast({'type': 'canvas_undo'}, excludeId: me.id);
        return;
      }

      if (type == 'canvas_clear' && me.id == drawerId) {
        strokes.clear();
        _broadcast({'type': 'canvas_clear'}, excludeId: me.id);
        return;
      }

      if (type == 'canvas_sync' && me.id == drawerId) {
        strokes
          ..clear()
          ..addAll(((msg['actions'] as List?) ?? const [])
              .map((e) => Map<String, dynamic>.from(e as Map)));
        _broadcast({'type': 'canvas_sync', 'actions': strokes}, excludeId: me.id);
        return;
      }

      if (type == 'hint_request' && me.id == drawerId && phase == 'drawing') {
        _revealRandomLetter();
        _broadcast({
          'type': 'tick',
          'timeLeft': timeLeft,
          'hintMask': maskWord(currentWord, revealed),
        });
        return;
      }

      if (type == 'reaction') {
        _broadcast({
          'type': 'reaction',
          'emoji': (msg['emoji'] ?? '🔥').toString(),
          'from': me.name,
        });
        return;
      }

      if (type == 'sabotage' && phase == 'drawing' && mode == 'sabotage') {
        final kind = (msg['kind'] ?? '').toString();
        final cost = kind == 'shield' ? 35 : 40;
        if (me.coins < cost) return;
        me.coins -= cost;
        if (kind == 'shield') {
          me.shielded = true;
          _broadcast({'type': 'chat', 'system': true, 'text': '🛡️ ${me.name} raised an Ink Shield!'});
          _broadcastState();
          return;
        }
        final drawer = players[drawerId];
        if (drawer != null && drawer.shielded) {
          drawer.shielded = false;
          _broadcast({'type': 'chat', 'system': true, 'text': '🛡️ ${drawer.name} blocked $kind!'});
          _broadcastState();
          return;
        }
        _broadcast({'type': 'sabotage', 'kind': kind, 'from': me.name, 'duration': 7});
        _broadcast({'type': 'chat', 'system': true, 'text': '⚡ ${me.name} triggered ${kind.toUpperCase()}!'});
        _broadcastState();
        return;
      }

      if (type == 'chat') {
        final text = (msg['text'] ?? '').toString().trim();
        if (text.isEmpty) return;
        if (phase == 'drawing' && me.id != drawerId && !me.guessed) {
          if (text.toLowerCase() == currentWord.toLowerCase()) {
            me.guessed = true;
            me.streak += 1;
            final ratio = (timeLeft / roundDuration).clamp(0.15, 1.0);
            final mult = me.streak >= 3 ? 1.5 : me.streak == 2 ? 1.25 : 1.0;
            final pts = ((150 + 350 * ratio) * mult).round();
            me.score += pts;
            me.coins += 25 + (20 * ratio).round();
            final drawer = players[drawerId];
            if (drawer != null) {
              drawer.score += 65;
              drawer.coins += 12;
            }
            _broadcast({
              'type': 'correct_guess',
              'playerId': me.id,
              'name': me.name,
              'points': pts,
              'streak': me.streak,
            });
            _broadcastState();
            final allGuessed = players.values.where((p) => p.id != drawerId).every((p) => p.guessed);
            if (allGuessed) _endTurn('all_guessed');
            return;
          }
          if (isCloseGuess(text, currentWord)) {
            _send(me, {'type': 'chat', 'system': true, 'close': true, 'text': '🔥 "$text" is burning hot!'});
            return;
          }
        }
        if (phase == 'drawing' && me.id == drawerId && text.toLowerCase().contains(currentWord.toLowerCase())) {
          _send(me, {'type': 'chat', 'system': true, 'text': "Don't spoil the secret word!"});
          return;
        }
        _broadcast({
          'type': 'chat',
          'from': me.name,
          'colorHex': me.colorHex,
          'text': text,
          'guessed': me.guessed,
        });
      }
    }, onDone: () {
      if (client == null) return;
      final id = client!.id;
      final name = client!.name;
      players.remove(id);
      _broadcast({'type': 'chat', 'system': true, 'text': '$name left the room.'});
      if (hostId == id && players.isNotEmpty) {
        hostId = players.keys.first;
      }
      if (drawerId == id && phase == 'drawing') {
        _endTurn('drawer_left');
      } else {
        _broadcastState();
      }
    });
  }

  void _startNextTurn() {
    _tickTimer?.cancel();
    _phaseTimer?.cancel();
    if (players.length < 2) {
      phase = 'lobby';
      _broadcastState();
      return;
    }
    final order = players.keys.toList();
    if (turnIndex >= order.length) {
      turnIndex = 0;
      roundNumber += 1;
    }
    if (roundNumber > totalRounds) {
      phase = 'game_over';
      currentWord = '';
      final podium = players.values.toList()..sort((a, b) => b.score.compareTo(a.score));
      _broadcast({
        'type': 'game_over',
        'podium': podium.map((p) => {'id': p.id, 'name': p.name, 'score': p.score, 'avatarIndex': p.avatarIndex, 'colorHex': p.colorHex}).toList(),
      });
      _broadcastState();
      return;
    }
    for (final p in players.values) {
      p.guessed = false;
    }
    strokes.clear();
    revealed.clear();
    drawerId = order[turnIndex % order.length];
    turnIndex += 1;
    phase = 'choosing';
    wordChoices = pickWordChoices(packIds, customWords: customWords);
    timeLeft = 15;
    currentWord = '';
    _broadcast({'type': 'canvas_clear'});
    _broadcastState();
    final drawer = players[drawerId];
    if (drawer != null) _send(drawer, {'type': 'word_choices', 'choices': wordChoices});

    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      timeLeft -= 1;
      _broadcast({'type': 'tick', 'timeLeft': timeLeft});
      if (timeLeft <= 0) {
        _beginDrawing(wordChoices.isNotEmpty ? wordChoices.first : 'rocket');
      }
    });
  }

  void _beginDrawing(String word) {
    _tickTimer?.cancel();
    _phaseTimer?.cancel();
    currentWord = word.toLowerCase().trim();
    phase = 'drawing';
    timeLeft = roundDuration;
    revealed.clear();
    strokes.clear();
    _broadcast({'type': 'canvas_clear'});
    _broadcast({
      'type': 'round_started',
      'drawerId': drawerId,
      'roundNumber': roundNumber,
      'totalRounds': totalRounds,
      'wordLength': currentWord.length,
      'hintMask': maskWord(currentWord, revealed),
      'duration': roundDuration,
    });
    final drawer = players[drawerId];
    if (drawer != null) _send(drawer, {'type': 'secret_word', 'word': currentWord});
    _broadcastState();

    final r1 = (roundDuration * 0.55).floor();
    final r2 = (roundDuration * 0.28).floor();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      timeLeft -= 1;
      if (timeLeft == r1 || timeLeft == r2) _revealRandomLetter();
      _broadcast({
        'type': 'tick',
        'timeLeft': timeLeft,
        'hintMask': maskWord(currentWord, revealed),
      });
      if (timeLeft <= 0) _endTurn('timeout');
    });
  }

  void _revealRandomLetter() {
    final cand = <int>[];
    for (var i = 0; i < currentWord.length; i++) {
      if (currentWord[i] != ' ' && !revealed.contains(i)) cand.add(i);
    }
    if (cand.length > 1) revealed.add(cand[_rng.nextInt(cand.length)]);
  }

  void _endTurn(String reason) {
    _tickTimer?.cancel();
    _phaseTimer?.cancel();
    phase = 'round_end';
    _broadcast({'type': 'round_ended', 'word': currentWord, 'reason': reason, 'room': _serializeRoom()});
    _phaseTimer = Timer(const Duration(seconds: 5), _startNextTurn);
  }
}

const String _miniWebClientHtml = '''
<!DOCTYPE html><html lang="en"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no"><title>SketchChaos LAN</title>
<style>*{box-sizing:border-box;margin:0;padding:0;font-family:system-ui,sans-serif}body{background:#0E1120;color:#F5F7FF;padding:12px;display:flex;flex-direction:column;align-items:center}h1{margin:6px 0;color:#FFC847}.card{width:100%;max-width:480px;background:#161B31;border:1px solid #2A3358;border-radius:16px;padding:12px;margin:8px 0}input,button{width:100%;padding:11px;border-radius:10px;border:1px solid #2E3861;background:#0F1426;color:#fff;font-size:1rem;margin:5px 0}button{background:linear-gradient(135deg,#FF5C77,#FF8C42);border:none;font-weight:700}canvas{width:100%;aspect-ratio:4/3;background:#fff;border-radius:12px;touch-action:none}.row{display:flex;gap:8px}.row>*{flex:1}#chat{max-height:110px;overflow:auto;font-size:.88rem;margin:6px 0}.hidden{display:none!important}.pill{background:#232C50;padding:5px 10px;border-radius:99px;font-size:.82rem;text-align:center}.sys{color:#FFC847;font-weight:600}</style></head>
<body><h1>🎨 SketchChaos LAN</h1><div id="join" class="card"><input id="nm" placeholder="Nickname" value="WebFriend"><input id="cd" value="__ROOM_CODE__" placeholder="Room Code"><button onclick="send({type:'join_room',name:nm.value,code:cd.value})">Join Live Game</button><p id="er" style="color:#FF6B81"></p></div>
<div id="game" class="card hidden"><div class="row" style="margin-bottom:6px"><div id="wd" class="pill">LOBBY</div><div id="tm" class="pill" style="flex:0 0 60px">0s</div></div><canvas id="cv" width="800" height="600"></canvas><div id="ch" class="row hidden"></div><div id="dt" class="row hidden"><button onclick="send({type:'canvas_undo'})">Undo</button><button onclick="send({type:'canvas_clear'})">Clear</button></div><div id="chat"></div><form class="row" onsubmit="event.preventDefault();if(ci.value.trim()){send({type:'chat',text:ci.value});ci.value='';}"><input id="ci" placeholder="Type guess..."><button style="flex:0 0 76px">Send</button></form><div class="row"><button onclick="send({type:'reaction',emoji:'🔥'})">🔥</button><button onclick="send({type:'reaction',emoji:'😂'})">😂</button><button onclick="send({type:'reaction',emoji:'🤯'})">🤯</button><button onclick="send({type:'reaction',emoji:'👑'})">👑</button></div></div>
<script>const ws=new WebSocket((location.protocol==='https:'?'wss://':'ws://')+location.host);let id='',room=null,word='',strokes=[],dr=false,cur=null;const cv=document.getElementById('cv'),ctx=cv.getContext('2d');
function clr(){ctx.fillStyle='#fff';ctx.fillRect(0,0,800,600)}clr();function send(m){if(ws.readyState===1)ws.send(JSON.stringify(m))}
function hex(v){return typeof v==='string'?v:'#'+((v>>>0)&0xFFFFFF).toString(16).padStart(6,'0')}
function rnd(){clr();for(const a of strokes){if(!a.points||!a.points.length)continue;ctx.strokeStyle=a.tool==='eraser'?'#fff':hex(a.color);ctx.lineWidth=(a.size||6)*1.4;ctx.lineCap='round';ctx.lineJoin='round';ctx.beginPath();ctx.moveTo(a.points[0].x*800,a.points[0].y*600);for(let i=1;i<a.points.length;i++)ctx.lineTo(a.points[i].x*800,a.points[i].y*600);ctx.stroke()}}
function log(t,c=''){const d=document.createElement('div');if(c)d.className=c;d.textContent=t;chat.appendChild(d);chat.scrollTop=chat.scrollHeight}
function upd(r){room=r;join.classList.add('hidden');game.classList.remove('hidden');const isD=r.drawerId===id;dt.classList.toggle('hidden',!isD);wd.textContent=r.phase==='lobby'?('CODE '+r.code+' ('+r.players.length+' players)'):(isD&&word?word.toUpperCase():r.hintMask);tm.textContent=(r.timeLeft||0)+'s'}
ws.onmessage=e=>{const m=JSON.parse(e.data);if(m.type==='error')er.textContent=m.message;if(m.type==='joined'){id=m.playerId;strokes=m.strokes||[];upd(m.room);rnd()}if(m.type==='room_state')upd(m.room);if(m.type==='word_choices'){ch.classList.remove('hidden');ch.innerHTML=m.choices.map(w=>`<button onclick="send({type:'choose_word',word:'\${w}'});ch.classList.add('hidden')">\${w}</button>`).join('')}if(m.type==='secret_word'){word=m.word;wd.textContent=word.toUpperCase()}if(m.type==='round_started'){if(m.drawerId!==id)word='';strokes=[];rnd()}if(m.type==='tick'){tm.textContent=m.timeLeft+'s';if(m.hintMask&&room&&room.drawerId!==id)wd.textContent=m.hintMask}if(m.type==='stroke_add'){strokes.push(m.action);rnd()}if(m.type==='stroke_update'){const i=strokes.findIndex(s=>s.id===m.action.id);if(i>=0)strokes[i]=m.action;else strokes.push(m.action);rnd()}if(m.type==='canvas_undo'){strokes.pop();rnd()}if(m.type==='canvas_clear'){strokes=[];rnd()}if(m.type==='canvas_sync'){strokes=m.actions||[];rnd()}if(m.type==='chat')log(m.system?m.text:m.from+': '+m.text,m.system?'sys':'');if(m.type==='correct_guess')log('🎉 '+m.name+' guessed it! +'+m.points,'sys');if(m.type==='round_ended')log('Word was: '+m.word.toUpperCase(),'sys')};
function pt(e){const r=cv.getBoundingClientRect();return{x:Math.max(0,Math.min(1,(e.clientX-r.left)/r.width)),y:Math.max(0,Math.min(1,(e.clientY-r.top)/r.height))}}
cv.onpointerdown=e=>{if(!room||room.drawerId!==id||room.phase!=='drawing')return;dr=true;cur={id:'w'+Date.now(),tool:'pen',color:0xFF111827,size:7,opacity:1,points:[pt(e)],symmetry:0,filled:false,seed:1};strokes.push(cur);rnd();send({type:'stroke_add',action:cur})};
cv.onpointermove=e=>{if(!dr||!cur)return;cur.points.push(pt(e));rnd();send({type:'stroke_update',action:cur})};window.onpointerup=()=>{dr=false;cur=null};
</script></body></html>
''';
