const http = require("http");
const https = require("https");
const fs = require("fs");
const path = require("path");

const PORT = process.env.PORT || 8080;
const SHEET_ID = process.env.SHEET_ID || "1bbUhuMdlloMUqricasZELagDDmdQ9t2_XDYfYOBgIRM";
const GID = process.env.SHEET_GID || "6309739";
const SHEET_CSV_URL = `https://docs.google.com/spreadsheets/d/${SHEET_ID}/export?format=csv&gid=${GID}`;
const INDEX_PATH = path.join(__dirname, "index.html");

function fetchUrl(url, redirectsLeft = 5) {
  return new Promise((resolve, reject) => {
    https
      .get(url, { headers: { "Cache-Control": "no-cache" } }, (res) => {
        if (res.statusCode >= 300 && res.statusCode < 400 && res.headers.location && redirectsLeft > 0) {
          return resolve(fetchUrl(res.headers.location, redirectsLeft - 1));
        }
        if (res.statusCode !== 200) {
          return reject(new Error(`Upstream status ${res.statusCode}`));
        }
        const chunks = [];
        res.on("data", (chunk) => chunks.push(chunk));
        res.on("end", () => resolve(Buffer.concat(chunks)));
      })
      .on("error", reject);
  });
}

const server = http.createServer(async (req, res) => {
  const reqPath = (req.url || "/").split("?")[0];

  if (reqPath === "/api/data") {
    try {
      const csvBuffer = await fetchUrl(SHEET_CSV_URL);
      res.writeHead(200, {
        "Content-Type": "text/csv; charset=utf-8",
        "Cache-Control": "no-store, no-cache, must-revalidate",
        "Access-Control-Allow-Origin": "*"
      });
      res.end(csvBuffer);
    } catch (err) {
      res.writeHead(502, { "Content-Type": "text/plain; charset=utf-8" });
      res.end(`Error fetching Google Sheet: ${err.message}`);
    }
    return;
  }

  if (reqPath === "/" || reqPath === "/index.html") {
    fs.readFile(INDEX_PATH, (err, data) => {
      if (err) {
        res.writeHead(500, { "Content-Type": "text/plain; charset=utf-8" });
        res.end("Failed to load index.html");
        return;
      }
      res.writeHead(200, {
        "Content-Type": "text/html; charset=utf-8",
        "Cache-Control": "no-store"
      });
      res.end(data);
    });
    return;
  }

  if (reqPath === "/health") {
    res.writeHead(200, { "Content-Type": "application/json" });
    res.end(JSON.stringify({ status: "ok" }));
    return;
  }

  res.writeHead(404, { "Content-Type": "text/plain; charset=utf-8" });
  res.end("Not Found");
});

server.listen(PORT, "0.0.0.0", () => {
  console.log(`Projects Complaints Dashboard listening on http://0.0.0.0:${PORT}`);
});
