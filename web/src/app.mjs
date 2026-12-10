import { evaluatePreFlight } from "./evaluator.mjs";

const els = {
  tabChecker: document.getElementById("tab-checker"),
  tabAudit: document.getElementById("tab-audit"),
  viewChecker: document.getElementById("view-checker"),
  viewAudit: document.getElementById("view-audit"),
  presetSelect: document.getElementById("preset-select"),
  assetType: document.getElementById("asset_type"),
  installedDate: document.getElementById("installed_date"),
  region: document.getElementById("region"),
  flareVent: document.getElementById("flare_vent_m3_per_day"),
  h2s: document.getElementById("h2s_mol_per_kmol"),
  ignition: document.getElementById("flare_ignition_type"),
  hasDehy: document.getElementById("has_glycol_dehydrator"),
  dehyWrap: document.getElementById("dehydrator-control-wrap"),
  dehyCtrl: document.getElementById("dehydrator_controlled"),
  attested: document.getElementById("conservation_attested"),
  evaluatedDate: document.getElementById("evaluated_date"),
  dateBtns: Array.from(document.querySelectorAll(".date-btn")),
  aerCard: document.getElementById("aer-card"),
  aerOutcome: document.getElementById("aer-outcome"),
  aerCitations: document.getElementById("aer-citations"),
  aerFailing: document.getElementById("aer-failing"),
  fedCard: document.getElementById("fed-card"),
  fedOutcome: document.getElementById("fed-outcome"),
  fedCitations: document.getElementById("fed-citations"),
  fedFailing: document.getElementById("fed-failing"),
  conflictPanel: document.getElementById("conflict-panel"),
  conflictTitle: document.getElementById("conflict-title"),
  conflictSummary: document.getElementById("conflict-summary"),
  routesBody: document.getElementById("routes-body"),
  openTraceBtn: document.getElementById("open-trace-btn"),
  closeTraceBtn: document.getElementById("close-trace-btn"),
  traceDrawer: document.getElementById("trace-drawer"),
  traceSteps: document.getElementById("trace-steps"),
  traceJson: document.getElementById("trace-json"),
  auditSummaryStrip: document.getElementById("audit-summary-strip"),
  auditSearch: document.getElementById("audit-search"),
  auditInstrument: document.getElementById("audit-instrument"),
  auditKind: document.getElementById("audit-kind"),
  auditBody: document.getElementById("audit-body"),
};

let scenarios = [];
let auditData = { summary: null, faults: [] };
let currentVerdict = null;

function esc(s) {
  return String(s ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function linkifySection(text) {
  const m = String(text).match(/(https?:\/\/[^\s)]+)/);
  if (!m) return esc(text);
  const url = m[1];
  const prefix = text.slice(0, m.index).replace(/\(\s*$/, "").trim();
  return `${esc(prefix)} — <a href="${esc(url)}" target="_blank" rel="noopener">Official PDF / Text</a>`;
}

function readFormInput() {
  const hasDehy = els.hasDehy.checked;
  let dehyCtrl = null;
  if (hasDehy) {
    if (els.dehyCtrl.value === "true") dehyCtrl = true;
    else if (els.dehyCtrl.value === "false") dehyCtrl = false;
  }
  return {
    evaluated_date: els.evaluatedDate.value || "2026-12-10",
    asset_type: els.assetType.value,
    region: els.region.value,
    installed_date: els.installedDate.value || "2022-06-01",
    flare_vent_m3_per_day: Number(els.flareVent.value || 0),
    h2s_mol_per_kmol: Number(els.h2s.value || 0),
    flare_ignition_type: els.ignition.value,
    has_glycol_dehydrator: hasDehy,
    dehydrator_controlled: dehyCtrl,
    conservation_attested: els.attested.checked,
  };
}

function applyScenario(item) {
  const v = item.verdict;
  const inp = v.input;
  els.assetType.value = inp.asset_type;
  els.installedDate.value = inp.installed_date;
  els.region.value = inp.region;
  els.flareVent.value = inp.flare_vent_m3_per_day;
  els.h2s.value = inp.h2s_mol_per_kmol;
  els.ignition.value = inp.flare_ignition_type;
  els.hasDehy.checked = Boolean(inp.has_glycol_dehydrator);
  els.dehyWrap.hidden = !els.hasDehy.checked;
  if (inp.dehydrator_controlled === true) els.dehyCtrl.value = "true";
  else if (inp.dehydrator_controlled === false) els.dehyCtrl.value = "false";
  else els.dehyCtrl.value = "none";

  const attested =
    inp.flare_vent_m3_per_day > 900 &&
    !v.proof_trace.some(
      (s) => s.rule_id === "D060-S2.5-SOLUTION-GAS-CONSERVATION" && s.satisfied === false
    );
  els.attested.checked = attested;
  els.evaluatedDate.value = v.evaluated_date;
  renderVerdict();
}

function renderVerdict() {
  els.dehyWrap.hidden = !els.hasDehy.checked;
  const evalDate = els.evaluatedDate.value;
  for (const btn of els.dateBtns) {
    btn.classList.toggle("active", btn.dataset.date === evalDate);
  }

  currentVerdict = evaluatePreFlight(readFormInput());
  const v = currentVerdict;

  els.aerCard.className = `panel verdict-card status-${v.aer_status.outcome}`;
  els.aerOutcome.textContent = v.aer_status.outcome;
  els.aerCitations.textContent = v.aer_status.citations.join(" · ");
  els.aerFailing.innerHTML = v.aer_status.failing_clauses
    .map((c) => `<li><code>${esc(c)}</code></li>`)
    .join("");

  els.fedCard.className = `panel verdict-card status-${v.federal_status.outcome}`;
  els.fedOutcome.textContent = v.federal_status.outcome;
  els.fedCitations.textContent = v.federal_status.citations.join(" · ");
  els.fedFailing.innerHTML = v.federal_status.failing_clauses
    .map((c) => `<li><code>${esc(c)}</code></li>`)
    .join("");

  els.conflictPanel.classList.toggle("has-conflict", v.equivalency_conflict.has_conflict);
  els.conflictTitle.textContent = v.equivalency_conflict.has_conflict
    ? "Equivalency Conflict Detected"
    : "AER / Federal Alignment";
  els.conflictSummary.textContent = v.equivalency_conflict.summary;

  els.routesBody.innerHTML = v.reporting_routes
    .map(
      (r) =>
        `<tr><td><strong>${esc(r.system)}</strong></td><td>${esc(r.directive)}</td><td>${esc(r.cadence)}</td><td>${esc(r.reason)}</td></tr>`
    )
    .join("");

  els.traceSteps.innerHTML = v.proof_trace
    .map(
      (s) => `
      <div class="trace-item ${s.satisfied ? "pass" : "fail"}">
        <div class="trace-top">
          <code>${esc(s.rule_id)}</code>
          <strong>${s.satisfied ? "SATISFIED" : "UNSATISFIED"}</strong>
        </div>
        <div>${esc(s.instrument)} · ${linkifySection(s.section)}</div>
        <p>${esc(s.note)}</p>
        <div class="trace-thm">Theorem: ${esc(s.lean_theorem)}</div>
      </div>`
    )
    .join("");

  els.traceJson.textContent = JSON.stringify(v, null, 2);
}

function renderAuditSummary() {
  const s = auditData.summary;
  if (!s) return;
  const metrics = [
    ["Instruments Audited", s.instrument_count],
    ["Sections Parsed", s.total_sections],
    ["Cross-References", s.total_cross_references],
    ["Verified Faults", s.total_faults],
    ["Out-of-Corpus Refs", s.external_out_of_corpus_refs],
  ];
  els.auditSummaryStrip.innerHTML = metrics
    .map(
      ([label, val]) =>
        `<div class="metric-box"><div class="metric-val">${esc(val)}</div><div class="metric-label">${esc(label)}</div></div>`
    )
    .join("");

  const instIds = Object.keys(s.instruments || {}).sort();
  for (const id of instIds) {
    const opt = document.createElement("option");
    opt.value = id;
    opt.textContent = `${id} (${s.instruments[id].fault_count})`;
    els.auditInstrument.appendChild(opt);
  }

  const kinds = Object.keys(s.faults_by_kind || {}).sort();
  for (const k of kinds) {
    const opt = document.createElement("option");
    opt.value = k;
    opt.textContent = `${k} (${s.faults_by_kind[k]})`;
    els.auditKind.appendChild(opt);
  }
}

function renderAuditTable() {
  const q = els.auditSearch.value.trim().toLowerCase();
  const inst = els.auditInstrument.value;
  const kind = els.auditKind.value;

  const filtered = auditData.faults.filter((f) => {
    if (inst && f.source_instrument !== inst) return false;
    if (kind && f.fault_kind !== kind) return false;
    if (q) {
      const hay = `${f.fault_id} ${f.fault_kind} ${f.source_instrument} ${f.source_clause_id} ${f.raw_reference} ${f.target_instrument} ${f.target_designation} ${f.evidence_excerpt}`.toLowerCase();
      if (!hay.includes(q)) return false;
    }
    return true;
  });

  els.auditBody.innerHTML = filtered
    .map(
      (f) => `
      <tr>
        <td><code>${esc(f.fault_id)}</code></td>
        <td><code>${esc(f.fault_kind)}</code></td>
        <td><strong>${esc(f.source_instrument)}</strong><br/><code>${esc(f.source_clause_id)}</code></td>
        <td>${esc(f.raw_reference)}</td>
        <td><code>${esc(f.target_instrument)}</code><br/>${esc(f.target_designation)}</td>
        <td>${esc(f.evidence_excerpt)}<br/><a href="${esc(f.source_url)}" target="_blank" rel="noopener">Official Source</a></td>
      </tr>`
    )
    .join("");
}

function switchTab(tab) {
  const isChecker = tab === "checker";
  els.viewChecker.hidden = !isChecker;
  els.viewAudit.hidden = isChecker;
  els.tabChecker.classList.toggle("active", isChecker);
  els.tabAudit.classList.toggle("active", !isChecker);
}

async function init() {
  const [scRes, auRes] = await Promise.all([
    fetch("./data/scenarios.json"),
    fetch("./data/audit.json"),
  ]);
  scenarios = await scRes.json();
  auditData = await auRes.json();

  scenarios.forEach((item, idx) => {
    const opt = document.createElement("option");
    opt.value = String(idx);
    opt.textContent = item.label;
    els.presetSelect.appendChild(opt);
  });

  els.presetSelect.addEventListener("change", () => {
    const item = scenarios[Number(els.presetSelect.value)];
    if (item) applyScenario(item);
  });

  for (const el of [
    els.assetType,
    els.installedDate,
    els.region,
    els.flareVent,
    els.h2s,
    els.ignition,
    els.hasDehy,
    els.dehyCtrl,
    els.attested,
    els.evaluatedDate,
  ]) {
    el.addEventListener("input", renderVerdict);
    el.addEventListener("change", renderVerdict);
  }

  for (const btn of els.dateBtns) {
    btn.addEventListener("click", () => {
      els.evaluatedDate.value = btn.dataset.date;
      renderVerdict();
    });
  }

  els.openTraceBtn.addEventListener("click", () => {
    els.traceDrawer.hidden = false;
  });
  els.closeTraceBtn.addEventListener("click", () => {
    els.traceDrawer.hidden = true;
  });

  els.tabChecker.addEventListener("click", () => switchTab("checker"));
  els.tabAudit.addEventListener("click", () => switchTab("audit"));

  els.auditSearch.addEventListener("input", renderAuditTable);
  els.auditInstrument.addEventListener("change", renderAuditTable);
  els.auditKind.addEventListener("change", renderAuditTable);

  renderAuditSummary();
  renderAuditTable();
  if (scenarios.length > 0) applyScenario(scenarios[0]);
  else renderVerdict();
}

init();
