# Deploying Projects Complaints Dashboard to Any Device

Because Google Sheets supports live CORS (`Access-Control-Allow-Origin: *`) and JSONP, your `index.html` now works **both with a backend server AND completely standalone**. Choose whichever option fits best:

---

## Option 1: Free Public URL in 10 Seconds (Zero Server Needed — Works on Any Device)
Use any free static host—no computer needs to stay running:
1. **Netlify Drop**: Open `https://app.netlify.com/drop` and drag-and-drop the folder `C:\Users\Administrator\.gemini\antigravity\scratch\complaints-dashboard` (or just `index.html`). You immediately get a public `https://....netlify.app` link that works on phones, tablets, and laptops anywhere.
2. **GitHub Pages / Cloudflare Pages / Vercel**: Push `index.html` to a repo and enable static hosting.

---

## Option 2: Host Directly Inside Google Apps Script (Free Google URL)
1. Open your Google Sheet → **Extensions → Apps Script**.
2. Replace `Code.gs` with the contents of `google-apps-script/Code.gs`.
3. Click **+** next to Files → **HTML** → name it `index` → paste the contents of `index.html`.
4. Click **Deploy → New deployment → Web app**:
   - **Execute as**: Me
   - **Who has access**: Anyone (or Anyone within your organization)
5. Share the generated `https://script.google.com/macros/s/.../exec` link to run on any device.

---

## Option 3: Deploy with Node.js Backend (`server.js`) on Render / Railway / VPS
Included files: `server.js`, `package.json`, `render.yaml`.
1. Push this folder to GitHub.
2. Create a free Web Service on **Render.com** (or **Railway.app** / **Fly.io**):
   - **Start Command**: `node server.js`
   - **Health Check Path**: `/health`
3. Your backend serves both `/` and `/api/data` publicly on HTTPS.

---

## Option 4: Local Wi-Fi / Office Network (Same Network Devices)
`server.ps1` now listens on all interfaces (`0.0.0.0:8080`):
- On this PC: `http://localhost:8080/`
- On any phone or laptop on the same Wi-Fi: `http://192.168.1.17:8080/`
*(If Windows Firewall prompts or blocks port 8080 from other devices, allow port 8080 inbound TCP.)*
