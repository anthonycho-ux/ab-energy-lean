import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { evaluatePreFlight } from "../src/evaluator.mjs";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, "..", "..");
const matrix = JSON.parse(
  fs.readFileSync(path.join(repoRoot, "audit", "verdicts-matrix.json"), "utf-8")
);

assert.equal(matrix.length, 16, "Expected 16 canonical Lean CLI verdict scenarios");

for (const item of matrix) {
  const leanVerdict = item.verdict;
  const attested = !leanVerdict.proof_trace.some(
    (s) =>
      s.rule_id === "D060-S2.5-SOLUTION-GAS-CONSERVATION" &&
      s.satisfied === false
  ) &&
    leanVerdict.input.flare_vent_m3_per_day > 900;

  const jsVerdict = evaluatePreFlight({
    evaluated_date: leanVerdict.evaluated_date,
    ...leanVerdict.input,
    conservation_attested: attested,
  });

  assert.deepStrictEqual(
    jsVerdict,
    leanVerdict,
    `Parity mismatch on ${item.id}: ${item.label}`
  );
}

console.log(`PARITY_OK: All ${matrix.length} JS verdicts match ab-energy-cli Lean 4 outputs bit-for-bit.`);
