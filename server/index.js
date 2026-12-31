/**
 * SketchChaos - 100% Free Multiplayer Server (Node.js + ws)
 * Supports:
 *  - Unlimited private & public rooms with 4-letter codes
 *  - Live normalized drawing stroke streaming, flood fills, shapes, stamps, undo/redo, clear
 *  - Classic Blitz & Ink Sabotage game modes
 *  - Close-guess ("burning hot") detector using Levenshtein distance
 *  - Progressive letter hints, streak multipliers, sabotage power-ups, reactions
 *  - Zero database required (in-memory, runs comfortably on any free tier!)
 *  - Also serves a built-in zero-install mobile web client at "/" so friends can join via browser!
 */
const http = require('http');
const { WebSocketServer, WebSocket } = require('ws');
const fs = require('fs');
const path = require('path');

const PORT = process.env.PORT || 8787;

const WORD_PACKS = {
  classic: ['rocket', 'pizza', 'guitar', 'bicycle', 'crown', 'castle', 'umbrella', 'octopus', 'lighthouse', 'robot', 'volcano', 'penguin', 'airplane', 'snowman', 'trophy', 'butterfly', 'rainbow', 'hamburger', 'camera', 'ghost', 'compass', 'lantern', 'mermaid', 'treasure', 'dragon', 'pirate', 'wizard', 'cactus', 'balloon', 'binoculars', 'telescope', 'pyramid', 'dolphin', 'submarine', 'windmill', 'anchor', 'tornado', 'headphones', 'microscope', 'accordion', 'skateboard', 'boomerang', 'hourglass', 'parachute', 'snowflake', 'flamingo', 'hedgehog', 'jellyfish', 'scarecrow', 'fireplace'],
  animals: ['cat', 'dog', 'elephant', 'giraffe', 'penguin', 'octopus', 'flamingo', 'kangaroo', 'chameleon', 'hedgehog', 'jellyfish', 'narwhal', 'panda', 'peacock', 'squirrel', 'toucan', 'walrus', 'axolotl', 'dolphin', 'shark', 'turtle', 'owl', 'fox', 'koala', 'llama', 'sloth', 'butterfly', 'ladybug', 'crab', 'lobster', 'whale', 'crocodile', 'zebra', 'monkey', 'raccoon', 'otter'],
  food: ['pizza', 'hamburger', 'sushi', 'taco', 'donut', 'cupcake', 'ice cream', 'popcorn', 'pancake', 'waffle', 'spaghetti', 'sandwich', 'pineapple', 'watermelon', 'avocado', 'croissant', 'pretzel', 'ramen', 'samosa', 'biryani', 'chai', 'mango', 'strawberry', 'chocolate', 'lollipop', 'cheese', 'broccoli', 'carrot', 'hotdog', 'french fries'],
  desi: ['chai', 'samosa', 'taj mahal', 'cricket', 'auto rickshaw', 'peacock', 'diya', 'kite', 'lotus', 'tabla', 'mango', 'biryani', 'jalebi', 'elephant', 'rangoli', 'bangle', 'turban', 'scooter', 'train', 'coconut', 'umbrella', 'monsoon', 'flute', 'garland', 'gulab jamun', 'dosa', 'chai cup', 'banyan tree', 'rickshaw', 'lantern'],
  gaming: ['controller', 'joystick', 'treasure chest', 'sword', 'shield', 'potion', 'dragon', 'castle', 'portal', 'laser', 'headset', 'pixel heart', 'trophy', 'boss fight', 'power up', 'slime', 'wizard hat', 'bow and arrow', 'spaceship', 'dungeon', 'armor', 'dice', 'chess piece', 'mushroom', 'coin', 'bomb', 'key', 'robot'],
  space: ['rocket', 'astronaut', 'saturn', 'ufo', 'alien', 'moon', 'comet', 'galaxy', 'telescope', 'satellite', 'meteor', 'black hole', 'solar panel', 'spaceship', 'crater', 'nebula', 'eclipse', 'constellation', 'sun', 'star', 'planet', 'mars rover', 'space station', 'wormhole'],
  movies: ['popcorn', 'clapperboard', 'lightsaber', 'superhero', 'wizard', 'vampire', 'zombie', 'pirate ship', 'magic wand', 'time machine', 'ghostbuster', 'red carpet', 'oscar', 'crown', 'mask', 'dinosaur', 'giant robot', 'detective', 'treasure map', 'jetpack', 'cowboy', 'ninja', 'samurai', 'spaceship'],
  objects: ['camera', 'clock', 'glasses', 'scissors', 'hammer', 'wrench', 'key', 'lock', 'umbrella', 'backpack', 'lantern', 'candle', 'mirror', 'trophy', 'guitar', 'violin', 'piano', 'drum', 'megaphone', 'microphone', 'envelope', 'book', 'pencil', 'paintbrush', 'bucket', 'ladder', 'wheel', 'magnet', 'battery', 'compass'],
};

function makeRoomCode() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  let code = '';
  for (let i = 0; i < 4; i++) code += chars[Math.floor(Math.random() * chars.length)];
  return code;
}

function levenshtein(a, b) {
  a = a.toLowerCase().trim();
  b = b.toLowerCase().trim();
  if (a === b) return 0;
  if (!a.length) return b.length;
  if (!b.length) return a.length;
  const v = Array.from({ length: b.length + 1 }, (_, i) => i);
  for (let i = 0; i < a.length; i++) {
    let prev = i + 1;
    for (let j = 0; j < b.length; j++) {
      const cost = a[i] === b[j] ? 0 : 1;
      const cur = Math.min(v[j + 1] + 1, prev + 1, v[j] + cost);
      v[j] = prev;
      prev = cur;
    }
    v[b.length] = prev;
  }
  return v[b.length];
}

function pickWordChoices(packIds) {
  const pool = [];
  const keys = Array.isArray(packIds) && packIds.length ? packIds : ['classic'];
  for (const k of keys) {
    if (WORD_PACKS[k]) pool.push(...WORD_PACKS[k]);
  }
  const unique = [...new Set(pool.length ? pool : WORD_PACKS.classic)];
  const picks = [];
  while (picks.length < 3 && unique.length > 0) {
    const idx = Math.floor(Math.random() * unique.length);
    picks.push(unique.splice(idx, 1)[0]);
  }
  return picks;
}

function maskWord(word, revealedIndices) {
  return [...word]
    .map((ch, i) => {
      if (ch === ' ') return '  ';
      if (revealedIndices.has(i)) return ch.toUpperCase();
      return '_';
    })
    .join(' ');
}

const rooms = new Map();

function broadcast(room, msg, excludeId = null) {
  const raw = JSON.stringify(msg);
  for (const p of room.players.values()) {
    if (p.id !== excludeId && p.ws && p.ws.readyState === WebSocket.OPEN) {
      p.ws.send(raw);
    }
  }
}

function send(ws, msg) {
  if (ws && ws.readyState === WebSocket.OPEN) {
    ws.send(JSON.stringify(msg));
  }
}

function serializeRoom(room) {
  return {
    code: room.code,
    name: room.name,
    hostId: room.hostId,
    isPublic: room.isPublic,
    mode: room.mode,
    packIds: room.packIds,
    totalRounds: room.totalRounds,
    roundDuration: room.roundDuration,
    phase: room.phase,
    roundNumber: room.roundNumber,
    drawerId: room.drawerId,
    timeLeft: room.timeLeft,
    wordLength: room.currentWord ? room.currentWord.length : 0,
    hintMask: room.currentWord ? maskWord(room.currentWord, room.revealed) : '',
    players: [...room.players.values()].map((p) => ({
      id: p.id,
      name: p.name,
      avatarIndex: p.avatarIndex,
      colorHex: p.colorHex,
      score: p.score,
      coins: p.coins,
      streak: p.streak,
      guessed: p.guessed,
      shielded: p.shielded,
      title: p.title || 'Sketcher',
    })),
  };
}

function broadcastState(room) {
  broadcast(room, { type: 'room_state', room: serializeRoom(room) });
}

function clearRoomTimers(room) {
  if (room.tickTimer) {
    clearInterval(room.tickTimer);
    room.tickTimer = null;
  }
  if (room.phaseTimer) {
    clearTimeout(room.phaseTimer);
    room.phaseTimer = null;
  }
}

function startNextTurn(room) {
  clearRoomTimers(room);
  if (room.players.size < 2) {
    room.phase = 'lobby';
    broadcastState(room);
    return;
  }
  const order = [...room.players.keys()];
  if (room.turnIndex >= order.length) {
    room.turnIndex = 0;
    room.roundNumber += 1;
  }
  if (room.roundNumber > room.totalRounds) {
    room.phase = 'game_over';
    room.currentWord = '';
    const podium = [...room.players.values()]
      .sort((a, b) => b.score - a.score)
      .map((p) => ({ id: p.id, name: p.name, score: p.score, avatarIndex: p.avatarIndex, colorHex: p.colorHex }));
    broadcast(room, { type: 'game_over', podium });
    broadcastState(room);
    return;
  }

  for (const p of room.players.values()) p.guessed = false;
  room.strokes = [];
  room.revealed = new Set();
  room.drawerId = order[room.turnIndex % order.length];
  room.turnIndex += 1;
  room.phase = 'choosing';
  room.wordChoices = pickWordChoices(room.packIds);
  room.timeLeft = 15;
  room.currentWord = '';

  broadcast(room, { type: 'canvas_clear' });
  broadcastState(room);
  const drawer = room.players.get(room.drawerId);
  if (drawer) {
    send(drawer.ws, { type: 'word_choices', choices: room.wordChoices });
  }

  room.tickTimer = setInterval(() => {
    room.timeLeft -= 1;
    broadcast(room, { type: 'tick', timeLeft: room.timeLeft });
    if (room.timeLeft <= 0) {
      beginDrawingPhase(room, room.wordChoices[0]);
    }
  }, 1000);
}

function beginDrawingPhase(room, word) {
  clearRoomTimers(room);
  room.currentWord = (word || 'rocket').toLowerCase().trim();
  room.phase = 'drawing';
  room.timeLeft = room.roundDuration;
  room.revealed = new Set();
  room.turnStartAt = Date.now();
  room.strokes = [];
  broadcast(room, { type: 'canvas_clear' });
  broadcast(room, {
    type: 'round_started',
    drawerId: room.drawerId,
    roundNumber: room.roundNumber,
    totalRounds: room.totalRounds,
    wordLength: room.currentWord.length,
    hintMask: maskWord(room.currentWord, room.revealed),
    duration: room.roundDuration,
  });
  const drawer = room.players.get(room.drawerId);
  if (drawer) {
    send(drawer.ws, { type: 'secret_word', word: room.currentWord });
  }
  broadcastState(room);

  const revealAt1 = Math.floor(room.roundDuration * 0.55);
  const revealAt2 = Math.floor(room.roundDuration * 0.28);

  room.tickTimer = setInterval(() => {
    room.timeLeft -= 1;
    if (room.timeLeft === revealAt1 || room.timeLeft === revealAt2) {
      revealRandomLetter(room);
    }
    broadcast(room, {
      type: 'tick',
      timeLeft: room.timeLeft,
      hintMask: maskWord(room.currentWord, room.revealed),
    });
    if (room.timeLeft <= 0) {
      endTurn(room, 'timeout');
    }
  }, 1000);
}

function revealRandomLetter(room) {
  const candidates = [];
  for (let i = 0; i < room.currentWord.length; i++) {
    if (room.currentWord[i] !== ' ' && !room.revealed.has(i)) candidates.push(i);
  }
  if (candidates.length > 1) {
    const pick = candidates[Math.floor(Math.random() * candidates.length)];
    room.revealed.add(pick);
  }
}

function endTurn(room, reason) {
  clearRoomTimers(room);
  room.phase = 'round_end';
  broadcast(room, {
    type: 'round_ended',
    word: room.currentWord,
    reason,
    room: serializeRoom(room),
  });
  room.phaseTimer = setTimeout(() => {
    startNextTurn(room);
  }, 6000);
}

function listPublicRooms() {
  const list = [];
  for (const r of rooms.values()) {
    if (r.isPublic && r.players.size < 12) {
      list.push({
        code: r.code,
        name: r.name,
        mode: r.mode,
        playerCount: r.players.size,
        maxPlayers: 12,
        phase: r.phase,
      });
    }
  }
  return list;
}

const server = http.createServer((req, res) => {
  if (req.url === '/health') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    return res.end(JSON.stringify({ ok: true, rooms: rooms.size, uptime: process.uptime() }));
  }
  if (req.url === '/rooms') {
    res.writeHead(200, { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' });
    return res.end(JSON.stringify({ rooms: listPublicRooms() }));
  }
  const webPath = path.join(__dirname, 'web_client.html');
  if (fs.existsSync(webPath)) {
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
    return fs.createReadStream(webPath).pipe(res);
  }
  res.writeHead(200, { 'Content-Type': 'text/plain' });
  res.end('SketchChaos Multiplayer Server is running! Connect via the SketchChaos Android APK.');
});

const wss = new WebSocketServer({ server });

wss.on('connection', (ws) => {
  let currentRoom = null;
  let player = null;

  ws.on('message', (raw) => {
    let msg;
    try {
      msg = JSON.parse(raw.toString());
    } catch {
      return;
    }

    if (msg.type === 'list_rooms') {
      return send(ws, { type: 'rooms_list', rooms: listPublicRooms() });
    }

    if (msg.type === 'create_room') {
      let code = makeRoomCode();
      while (rooms.has(code)) code = makeRoomCode();
      const id = 'p_' + Math.random().toString(36).slice(2, 10);
      player = {
        id,
        name: String(msg.name || 'Artist').slice(0, 18),
        avatarIndex: Number(msg.avatarIndex || 0),
        colorHex: String(msg.colorHex || '#FF5C77'),
        title: String(msg.title || 'Sketcher'),
        score: 0,
        coins: 60,
        streak: 0,
        guessed: false,
        shielded: false,
        ws,
      };
      currentRoom = {
        code,
        name: String(msg.roomName || `${player.name}'s Room`).slice(0, 28),
        hostId: id,
        isPublic: Boolean(msg.isPublic),
        mode: msg.mode === 'sabotage' ? 'sabotage' : 'classic',
        packIds: Array.isArray(msg.packIds) && msg.packIds.length ? msg.packIds : ['classic'],
        totalRounds: Math.min(8, Math.max(1, Number(msg.totalRounds || 3))),
        roundDuration: Math.min(120, Math.max(30, Number(msg.roundDuration || 75))),
        phase: 'lobby',
        roundNumber: 1,
        turnIndex: 0,
        drawerId: null,
        timeLeft: 0,
        currentWord: '',
        wordChoices: [],
        revealed: new Set(),
        strokes: [],
        players: new Map([[id, player]]),
        tickTimer: null,
        phaseTimer: null,
      };
      rooms.set(code, currentRoom);
      send(ws, { type: 'joined', playerId: id, room: serializeRoom(currentRoom) });
      return;
    }

    if (msg.type === 'join_room') {
      const code = String(msg.code || '').toUpperCase().trim();
      const room = rooms.get(code);
      if (!room) return send(ws, { type: 'error', message: `Room ${code} not found.` });
      if (room.players.size >= 12) return send(ws, { type: 'error', message: 'Room is full.' });
      const id = 'p_' + Math.random().toString(36).slice(2, 10);
      player = {
        id,
        name: String(msg.name || 'Player').slice(0, 18),
        avatarIndex: Number(msg.avatarIndex || 0),
        colorHex: String(msg.colorHex || '#2EE6D6'),
        title: String(msg.title || 'Sketcher'),
        score: 0,
        coins: 60,
        streak: 0,
        guessed: false,
        shielded: false,
        ws,
      };
      currentRoom = room;
      room.players.set(id, player);
      send(ws, { type: 'joined', playerId: id, room: serializeRoom(room), strokes: room.strokes });
      broadcast(room, { type: 'chat', system: true, text: `${player.name} joined the canvas!` });
      broadcastState(room);
      return;
    }

    if (!currentRoom || !player) return;

    if (msg.type === 'start_game' && currentRoom.hostId === player.id) {
      for (const p of currentRoom.players.values()) {
        p.score = 0;
        p.coins = 60;
        p.streak = 0;
        p.guessed = false;
        p.shielded = false;
      }
      currentRoom.roundNumber = 1;
      currentRoom.turnIndex = 0;
      startNextTurn(currentRoom);
      return;
    }

    if (msg.type === 'update_settings' && currentRoom.hostId === player.id) {
      if (msg.mode) currentRoom.mode = msg.mode === 'sabotage' ? 'sabotage' : 'classic';
      if (Array.isArray(msg.packIds) && msg.packIds.length) currentRoom.packIds = msg.packIds;
      if (msg.totalRounds) currentRoom.totalRounds = Math.min(8, Math.max(1, Number(msg.totalRounds)));
      if (msg.roundDuration) currentRoom.roundDuration = Math.min(120, Math.max(30, Number(msg.roundDuration)));
      broadcastState(currentRoom);
      return;
    }

    if (msg.type === 'choose_word' && currentRoom.drawerId === player.id && currentRoom.phase === 'choosing') {
      beginDrawingPhase(currentRoom, String(msg.word || 'rocket'));
      return;
    }

    if (msg.type === 'stroke_add' && currentRoom.drawerId === player.id && currentRoom.phase === 'drawing') {
      currentRoom.strokes.push(msg.action);
      broadcast(currentRoom, { type: 'stroke_add', action: msg.action }, player.id);
      return;
    }

    if (msg.type === 'stroke_update' && currentRoom.drawerId === player.id && currentRoom.phase === 'drawing') {
      const idx = currentRoom.strokes.findIndex((s) => s.id === msg.action.id);
      if (idx >= 0) currentRoom.strokes[idx] = msg.action;
      else currentRoom.strokes.push(msg.action);
      broadcast(currentRoom, { type: 'stroke_update', action: msg.action }, player.id);
      return;
    }

    if (msg.type === 'canvas_undo' && currentRoom.drawerId === player.id) {
      currentRoom.strokes.pop();
      broadcast(currentRoom, { type: 'canvas_undo' }, player.id);
      return;
    }

    if (msg.type === 'canvas_clear' && currentRoom.drawerId === player.id) {
      currentRoom.strokes = [];
      broadcast(currentRoom, { type: 'canvas_clear' }, player.id);
      return;
    }

    if (msg.type === 'canvas_sync' && currentRoom.drawerId === player.id) {
      currentRoom.strokes = Array.isArray(msg.actions) ? msg.actions : [];
      broadcast(currentRoom, { type: 'canvas_sync', actions: currentRoom.strokes }, player.id);
      return;
    }

    if (msg.type === 'hint_request' && currentRoom.drawerId === player.id && currentRoom.phase === 'drawing') {
      revealRandomLetter(currentRoom);
      broadcast(currentRoom, {
        type: 'tick',
        timeLeft: currentRoom.timeLeft,
        hintMask: maskWord(currentRoom.currentWord, currentRoom.revealed),
      });
      return;
    }

    if (msg.type === 'reaction') {
      broadcast(currentRoom, {
        type: 'reaction',
        emoji: String(msg.emoji || '🔥').slice(0, 4),
        from: player.name,
      });
      return;
    }

    if (msg.type === 'sabotage' && currentRoom.phase === 'drawing' && currentRoom.mode === 'sabotage') {
      const kind = String(msg.kind || '');
      const cost = kind === 'shield' ? 35 : 40;
      if (player.coins < cost) return;
      player.coins -= cost;
      if (kind === 'shield') {
        player.shielded = true;
        broadcast(currentRoom, { type: 'chat', system: true, text: `🛡️ ${player.name} activated an Ink Shield!` });
        broadcastState(currentRoom);
        return;
      }
      const drawer = currentRoom.players.get(currentRoom.drawerId);
      if (drawer && drawer.shielded) {
        drawer.shielded = false;
        broadcast(currentRoom, { type: 'chat', system: true, text: `🛡️ ${drawer.name}'s Shield blocked ${kind.toUpperCase()}!` });
        broadcastState(currentRoom);
        return;
      }
      broadcast(currentRoom, {
        type: 'sabotage',
        kind,
        from: player.name,
        duration: 7,
      });
      broadcast(currentRoom, { type: 'chat', system: true, text: `⚡ ${player.name} unleashed ${kind.toUpperCase()}!` });
      broadcastState(currentRoom);
      return;
    }

    if (msg.type === 'chat') {
      const text = String(msg.text || '').trim().slice(0, 80);
      if (!text) return;
      if (currentRoom.phase === 'drawing' && currentRoom.drawerId !== player.id && !player.guessed) {
        const cleanGuess = text.toLowerCase();
        const target = currentRoom.currentWord.toLowerCase();
        if (cleanGuess === target) {
          player.guessed = true;
          player.streak += 1;
          const speedRatio = Math.max(0.15, currentRoom.timeLeft / currentRoom.roundDuration);
          const streakMult = player.streak >= 3 ? 1.5 : player.streak === 2 ? 1.25 : 1.0;
          const pts = Math.round((150 + 350 * speedRatio) * streakMult);
          player.score += pts;
          player.coins += 25 + Math.round(20 * speedRatio);
          const drawer = currentRoom.players.get(currentRoom.drawerId);
          if (drawer) {
            drawer.score += 65;
            drawer.coins += 12;
          }
          broadcast(currentRoom, {
            type: 'correct_guess',
            playerId: player.id,
            name: player.name,
            points: pts,
            streak: player.streak,
          });
          broadcastState(currentRoom);
          const allGuessed = [...currentRoom.players.values()]
            .filter((p) => p.id !== currentRoom.drawerId)
            .every((p) => p.guessed);
          if (allGuessed) endTurn(currentRoom, 'all_guessed');
          return;
        }
        const dist = levenshtein(cleanGuess, target);
        if (dist <= Math.max(2, Math.floor(target.length * 0.3)) && target.length >= 4) {
          send(ws, { type: 'chat', system: true, close: true, text: `🔥 "${text}" is burning hot!` });
          return;
        }
      }
      if (currentRoom.phase === 'drawing' && currentRoom.drawerId === player.id) {
        if (text.toLowerCase().includes(currentRoom.currentWord.toLowerCase())) {
          return send(ws, { type: 'chat', system: true, text: "Shh! Don't type the secret word!" });
        }
      }
      broadcast(currentRoom, {
        type: 'chat',
        from: player.name,
        colorHex: player.colorHex,
        text,
        guessed: player.guessed,
      });
    }
  });

  ws.on('close', () => {
    if (!currentRoom || !player) return;
    currentRoom.players.delete(player.id);
    broadcast(currentRoom, { type: 'chat', system: true, text: `${player.name} left the room.` });
    if (currentRoom.players.size === 0) {
      clearRoomTimers(currentRoom);
      rooms.delete(currentRoom.code);
      return;
    }
    if (currentRoom.hostId === player.id) {
      currentRoom.hostId = [...currentRoom.players.keys()][0];
    }
    if (currentRoom.drawerId === player.id && currentRoom.phase === 'drawing') {
      endTurn(currentRoom, 'drawer_left');
    } else {
      broadcastState(currentRoom);
    }
  });
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`SketchChaos server running on http://localhost:${PORT} (WebSocket ready!)`);
});
