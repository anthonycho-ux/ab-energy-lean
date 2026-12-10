export const D060_SOURCE_URL = "https://static.aer.ca/prd/documents/directives/Directive060.pdf";
export const D084_SOURCE_URL = "https://static.aer.ca/prd/documents/directives/Directive084.pdf";
export const FED_SOURCE_URL = "https://canadagazette.gc.ca/rp-pr/p2/2025/2025-12-17/html/sor-dors280-eng.html";

function parseIso(iso) {
  const parts = String(iso || "").trim().split("-");
  if (parts.length !== 3) return null;
  const y = Number(parts[0]);
  const m = Number(parts[1]);
  const d = Number(parts[2]);
  if (!Number.isInteger(y) || !Number.isInteger(m) || !Number.isInteger(d)) return null;
  return y * 10000 + m * 100 + d;
}

function toMilli(val) {
  const n = Number(val);
  if (!Number.isFinite(n) || n < 0) return 0;
  return Math.round(n * 1000);
}

function fromMilli(milli) {
  return Number((milli / 1000).toFixed(3));
}

function summarizeJurisdiction(evals) {
  const hasFail = evals.some((e) => e.hardFail);
  const hasCond = evals.some((e) => e.conditional);
  const outcome = hasFail ? "FAIL" : hasCond ? "CONDITIONAL" : "PASS";
  const citations = evals.map((e) => e.citation);
  const failing_clauses = evals
    .filter((e) => e.hardFail || e.conditional)
    .map((e) => e.step.rule_id);
  return { outcome, citations, failing_clauses };
}

export function evaluatePreFlight(rawInput) {
  const evalIso = rawInput.evaluated_date || "2026-12-10";
  const instIso = rawInput.installed_date || "2022-06-01";
  const evalOrd = parseIso(evalIso);
  const instOrd = parseIso(instIso);
  const volMilli = toMilli(rawInput.flare_vent_m3_per_day);
  const h2sMilli = toMilli(rawInput.h2s_mol_per_kmol);
  const region = rawInput.region || "general_alberta";
  const assetType = rawInput.asset_type || "battery";
  const ignition = rawInput.flare_ignition_type || "none";
  const hasDehy = Boolean(rawInput.has_glycol_dehydrator);
  const dehyCtrl =
    rawInput.dehydrator_controlled === true
      ? true
      : rawInput.dehydrator_controlled === false
        ? false
        : null;
  const attested = Boolean(rawInput.conservation_attested);

  const ORD_2028 = 20280101;
  const ORD_2030 = 20300101;
  const OVG_CAP = 500000;
  const CONS_THRESH = 900000;
  const SOUR_H2S = 10000;

  const aerEvals = [];

  if (region === "peace_river") {
    const fails = ignition === "none" && volMilli > 0;
    aerEvals.push({
      step: {
        rule_id: "D084-S3.1-PEACE-RIVER-NO-ROUTINE-VENT",
        instrument: "AER Directive 084",
        section: `s. 2.1 & s. 3.1 (${D084_SOURCE_URL})`,
        satisfied: !fails,
        note: fails
          ? "Peace River Area override: Directive 084 prohibits routine venting; solution gas must be conserved or combusted."
          : "Peace River Area routine venting ban satisfied (no unlit/uncontrolled routine venting).",
        lean_theorem: "AbEnergy.Theorems.peace_river_strictly_stricter_than_general",
      },
      citation: "AER Directive 084 s. 2.1 & s. 3.1",
      hardFail: fails,
      conditional: false,
    });
  }

  if (region === "general_alberta") {
    const fails = ignition === "none" && volMilli > OVG_CAP;
    aerEvals.push({
      step: {
        rule_id: "D060-S8.1-OVG-ROUTINE-VENT-LIMIT",
        instrument: "AER Directive 060 (Mar 2026)",
        section: `s. 8.1 (${D060_SOURCE_URL})`,
        satisfied: !fails,
        note: fails
          ? "Routine vent volume exceeds 500 m3/day (15,000 m3/month Overall Vent Gas cap)."
          : ignition === "none" && volMilli > 0
            ? "Routine vent volume <= 500 m3/day fits pre-2030 Directive 060 OVG cap (subject to Federal CEPA check)."
            : "Directive 060 s. 8.1 OVG routine vent limit satisfied.",
        lean_theorem: "AbEnergy.Theorems.peace_river_strictly_stricter_than_general",
      },
      citation: "AER Directive 060 s. 8.1",
      hardFail: fails,
      conditional: false,
    });
  }

  {
    const triggered = volMilli > CONS_THRESH;
    const cond = triggered && !attested;
    aerEvals.push({
      step: {
        rule_id: "D060-S2.5-SOLUTION-GAS-CONSERVATION",
        instrument: "AER Directive 060 (Mar 2026)",
        section: `s. 2.5 & s. 3.5 (${D060_SOURCE_URL})`,
        satisfied: !cond,
        note: !triggered
          ? "Flare/vent volume <= 900 m3/day; mandatory economic conservation evaluation threshold not exceeded."
          : attested
            ? "Volume > 900 m3/day; human attestation confirms economic conservation & 500 m resident setback compliance."
            : "Volume > 900 m3/day requires documented economic conservation evaluation & 500 m resident notification (HumanAttestation pending).",
        lean_theorem: "AbEnergy.Theorems.conservation_threshold_conditional_when_unattested",
      },
      citation: "AER Directive 060 s. 2.5 & s. 3.5",
      hardFail: false,
      conditional: cond,
    });
  }

  {
    const isSour = h2sMilli >= SOUR_H2S;
    const hasGas = volMilli > 0;
    const badIgn = ignition === "none" || ignition === "manual";
    const fails = isSour && hasGas && badIgn;
    aerEvals.push({
      step: {
        rule_id: "D060-S3.3-SOUR-GAS-COMBUSTION",
        instrument: "AER Directive 060 (Mar 2026)",
        section: `s. 3.3 & s. 7.1 (${D060_SOURCE_URL})`,
        satisfied: !fails,
        note: fails
          ? "H2S >= 10 mol/kmol (1% sour gas) with active flow requires automatic or continuous ignition; manual/none is prohibited."
          : isSour
            ? "Sour gas (>= 10 mol/kmol H2S) ignition requirement satisfied."
            : "H2S < 10 mol/kmol; sour-gas continuous/auto ignition escalation not triggered.",
        lean_theorem: "AbEnergy.Theorems.sour_gas_rejects_manual_ignition",
      },
      citation: "AER Directive 060 s. 3.3 & s. 7.1",
      hardFail: fails,
      conditional: false,
    });
  }

  {
    const active2030 = evalOrd >= ORD_2030;
    const newVintage2030 = instOrd >= ORD_2030;
    const hasGas = volMilli > 0;
    const autoOrCont = ignition === "automatic" || ignition === "continuous";
    const fails = active2030 && newVintage2030 && hasGas && !autoOrCont;
    aerEvals.push({
      step: {
        rule_id: "D060-2030-S7.1.2-AUTO-IGNITION",
        instrument: "AER Directive 060 (Mar 2026 / Bulletin 2026-12)",
        section: `s. 7.1.2 (${D060_SOURCE_URL})`,
        satisfied: !fails,
        note: fails
          ? "Post-2030-01-01 installation: continuous or automatic flare ignition is mandatory; biweekly fugitive flare screening also applies unless continuous."
          : active2030 && hasGas && ignition !== "continuous"
            ? "Legacy pre-2030 installation satisfies s. 7.1.2 ignition grandfathering, subject to biweekly flare-stack fugitive screening & monthly unlit flare reporting."
            : "Directive 060 Jan 1, 2030 automatic/continuous ignition gate satisfied.",
        lean_theorem: "AbEnergy.Theorems.d060_2030_manual_ignition_rejected",
      },
      citation: "AER Directive 060 s. 7.1.2 (2030)",
      hardFail: fails,
      conditional: false,
    });
  }

  if (hasDehy) {
    const active2030 = evalOrd >= ORD_2030;
    const newVintage2030 = instOrd >= ORD_2030;
    let hardFail = false;
    let cond = false;
    let note =
      "Pre-2030 glycol dehydrator exempt from 2030 AER new-unit control gate (Directive 039 benzene reporting still applies).";
    if (active2030 && newVintage2030) {
      if (dehyCtrl === true) {
        note = "Post-2030 glycol dehydrator has engineered methane/benzene emission control.";
      } else if (dehyCtrl === false) {
        hardFail = true;
        note = "Post-2030-01-01 glycol dehydrator requires methane emission capture/control.";
      } else {
        cond = true;
        note = "Glycol dehydrator control status unspecified for post-2030-01-01 installation.";
      }
    }
    aerEvals.push({
      step: {
        rule_id: "D060-2030-S8.4-GLYCOL-DEHYDRATOR",
        instrument: "AER Directive 060 (Mar 2026 / Bulletin 2026-12)",
        section: `s. 8.4 (${D060_SOURCE_URL})`,
        satisfied: !hardFail && !cond,
        note,
        lean_theorem: "AbEnergy.Theorems.d060_2030_manual_ignition_rejected",
      },
      citation: "AER Directive 060 s. 8.4 (2030)",
      hardFail,
      conditional: cond,
    });
  }

  const fedEvals = [];

  {
    const active2028 = evalOrd >= ORD_2028;
    const new2028 = instOrd >= ORD_2028;
    const venting = ignition === "none" && volMilli > 0;
    const fails = active2028 && new2028 && venting;
    fedEvals.push({
      step: {
        rule_id: "FED-SOR-2025-280-S26-2028-NEW-FACILITY-ZERO-VENT",
        instrument: "Federal Enhanced Methane Regs (CEPA SOR/2025-280)",
        section: `s. 26 (${FED_SOURCE_URL})`,
        satisfied: !fails,
        note: fails
          ? "Federal SOR/2025-280: facilities starting operations on/after 2028-01-01 are prohibited from routine hydrocarbon venting."
          : "Federal 2028 new-facility zero-venting gate satisfied.",
        lean_theorem: "AbEnergy.Theorems.federal_2028_new_facility_equivalency_conflict",
      },
      citation: "CEPA SOR/2025-280 s. 26 (2028)",
      hardFail: fails,
      conditional: false,
    });
  }

  {
    const active2030 = evalOrd >= ORD_2030;
    const venting = ignition === "none" && volMilli > 0;
    const fails = active2030 && venting;
    fedEvals.push({
      step: {
        rule_id: "FED-SOR-2025-280-S30-2030-ROUTINE-VENT-BAN",
        instrument: "Federal Enhanced Methane Regs (CEPA SOR/2025-280)",
        section: `s. 30 (${FED_SOURCE_URL})`,
        satisfied: !fails,
        note: fails
          ? "Federal SOR/2025-280: effective 2030-01-01, routine methane venting is prohibited for ALL facilities regardless of vintage."
          : "Federal 2030 all-facility routine venting ban satisfied.",
        lean_theorem: "AbEnergy.Theorems.federal_2030_legacy_venting_equivalency_conflict",
      },
      citation: "CEPA SOR/2025-280 s. 30 (2030)",
      hardFail: fails,
      conditional: false,
    });
  }

  if (hasDehy) {
    const active2030 = evalOrd >= ORD_2030;
    let hardFail = false;
    let cond = false;
    let note = "Federal 2030 glycol dehydrator control mandate not yet active on evaluated_date.";
    if (active2030) {
      if (dehyCtrl === true) {
        note = "Federal SOR/2025-280 s. 34: glycol dehydrator emission control confirmed.";
      } else if (dehyCtrl === false) {
        hardFail = true;
        note =
          "Federal SOR/2025-280 s. 34: effective 2030-01-01, uncontrolled glycol dehydrators are prohibited across all vintages.";
      } else {
        cond = true;
        note = "Federal SOR/2025-280 s. 34: glycol dehydrator control attestation pending for 2030 target.";
      }
    }
    fedEvals.push({
      step: {
        rule_id: "FED-SOR-2025-280-S34-2030-DEHYDRATOR-CONTROL",
        instrument: "Federal Enhanced Methane Regs (CEPA SOR/2025-280)",
        section: `s. 34 (${FED_SOURCE_URL})`,
        satisfied: !hardFail && !cond,
        note,
        lean_theorem: "AbEnergy.Theorems.federal_2030_legacy_venting_equivalency_conflict",
      },
      citation: "CEPA SOR/2025-280 s. 34 (2030)",
      hardFail,
      conditional: cond,
    });
  }

  const aer_status = summarizeJurisdiction(aerEvals);
  const federal_status = summarizeJurisdiction(fedEvals);
  const aerPermits = aer_status.outcome !== "FAIL";
  const fedPermits = federal_status.outcome !== "FAIL";

  let equivalency_conflict;
  if (aerPermits && !fedPermits) {
    equivalency_conflict = {
      has_conflict: true,
      summary: `Equivalency conflict: AER permits operation (${aer_status.outcome}) while Federal CEPA SOR/2025-280 fails (${federal_status.failing_clauses.join(", ")}).`,
    };
  } else if (!aerPermits && fedPermits) {
    equivalency_conflict = {
      has_conflict: true,
      summary: `Equivalency divergence: Federal CEPA SOR/2025-280 passes while AER fails (${aer_status.failing_clauses.join(", ")}).`,
    };
  } else {
    equivalency_conflict = {
      has_conflict: false,
      summary: `AER (${aer_status.outcome}) and Federal CEPA SOR/2025-280 (${federal_status.outcome}) are aligned on ${evalIso}.`,
    };
  }

  const reporting_routes = [
    {
      system: "Petrinex",
      directive: "Directive 007 & Directive 060",
      cadence: "monthly",
      reason:
        evalOrd >= ORD_2030
          ? "Monthly volumetric flare, vent, and post-2030 unlit flare gas disposition reporting."
          : "Monthly volumetric flare, incinerating, and vent disposition reporting.",
    },
    {
      system: "OneStop",
      directive: "Directive 060 (s. 8.10)",
      cadence: "annual",
      reason: "Annual methane emissions inventory and Fugitive Emissions Management Program (FEMP) summary.",
    },
  ];
  if (region === "peace_river") {
    reporting_routes.push({
      system: "OneStop",
      directive: "Directive 084",
      cadence: "monthly",
      reason: "Peace River Area monthly LDAR/leak & venting upload plus annual conservation performance survey.",
    });
  }
  if (hasDehy) {
    reporting_routes.push({
      system: "OneStop",
      directive: "Directive 039 & Directive 060",
      cadence: "annual",
      reason: "Annual glycol dehydrator benzene and methane emission control inventory.",
    });
  }

  const inputOut = {
    asset_type: assetType,
    region,
    installed_date: instIso,
    flare_vent_m3_per_day: fromMilli(volMilli),
    h2s_mol_per_kmol: fromMilli(h2sMilli),
    flare_ignition_type: ignition,
    has_glycol_dehydrator: hasDehy,
  };
  if (dehyCtrl !== null) {
    inputOut.dehydrator_controlled = dehyCtrl;
  }

  return {
    schema_version: "1.0.0",
    evaluated_date: evalIso,
    input: inputOut,
    aer_status,
    federal_status,
    equivalency_conflict,
    reporting_routes,
    proof_trace: [...aerEvals, ...fedEvals].map((e) => e.step),
  };
}
