import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const webRoot = path.resolve(__dirname, "..");
const repoRoot = path.resolve(webRoot, "..");
const srcDir = path.join(webRoot, "src");
const distDir = path.join(webRoot, "dist");
const dataDir = path.join(distDir, "data");

fs.rmSync(distDir, { recursive: true, force: true });
fs.mkdirSync(dataDir, { recursive: true });

for (const file of fs.readdirSync(srcDir)) {
  fs.copyFileSync(path.join(srcDir, file), path.join(distDir, file));
}

function parseCsv(csvText) {
  const rows = [];
  let row = [];
  let field = "";
  let inQuotes = false;
  for (let i = 0; i < csvText.length; i++) {
    const ch = csvText[i];
    if (inQuotes) {
      if (ch === '"') {
        if (csvText[i + 1] === '"') {
          field += '"';
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field += ch;
      }
    } else {
      if (ch === '"') {
        inQuotes = true;
      } else if (ch === ",") {
        row.push(field);
        field = "";
      } else if (ch === "\n") {
        row.push(field);
        if (row.length > 1 || row[0] !== "") rows.push(row);
        row = [];
        field = "";
      } else if (ch !== "\r") {
        field += ch;
      }
    }
  }
  if (field.length > 0 || row.length > 0) {
    row.push(field);
    rows.push(row);
  }
  const [header, ...body] = rows;
  return body.map((cols) => {
    const obj = {};
    header.forEach((h, idx) => {
      obj[h] = cols[idx] ?? "";
    });
    return obj;
  });
}

const matrixPath = path.join(repoRoot, "audit", "verdicts-matrix.json");
const matrix = JSON.parse(fs.readFileSync(matrixPath, "utf-8"));
fs.writeFileSync(path.join(dataDir, "scenarios.json"), JSON.stringify(matrix, null, 2));

const summary = JSON.parse(fs.readFileSync(path.join(repoRoot, "audit", "summary.json"), "utf-8"));
const faults = parseCsv(fs.readFileSync(path.join(repoRoot, "audit", "faults.csv"), "utf-8"));
fs.writeFileSync(path.join(dataDir, "audit.json"), JSON.stringify({ summary, faults }, null, 2));

console.log(`Built web/dist (${matrix.length} Lean scenarios, ${faults.length} audit faults).`);
