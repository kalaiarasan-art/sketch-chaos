# SketchChaos Free Multiplayer Server

This server lets players around the world play **SketchChaos** online for **$0 / free** (no database, no Firebase billing, no API keys needed).

## Option 1: Instant Free Wi-Fi / Hotspot Hosting (No Server Needed!)
Inside the SketchChaos Android APK:
1. Open **Online & LAN Hub** → **Host Wi-Fi / Hotspot Room**
2. Share the **Room Code** + **IP address** (e.g. `192.168.43.1:8787`)
3. Friends join either from the **SketchChaos APK** OR by opening `http://<ip>:8787` in any mobile/desktop browser!

## Option 2: Run Free on Your Computer / Termux
```bash
cd server
npm install
npm start
```
Server runs on `ws://<your-ip>:8787`.

## Option 3: Deploy Free Online (Render.com Free Tier)
1. Push the `server/` folder to a free GitHub repo.
2. Go to [render.com](https://render.com) → **New Web Service** → connect your repo.
3. Choose **Free** plan, Build: `npm install`, Start: `npm start`.
4. Copy your `wss://your-app.onrender.com` URL into the **SketchChaos APK** → **Online & LAN Hub** → **Connect Server URL**!
