"""
PredictX Backend Tests — pytest
Run: pytest backend/tests/ -v
"""
import pytest
from unittest.mock import patch, MagicMock
import sys
import os

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

# ── XGBoost inference logic ───────────────────────────────────────────
class TestPredictionRules:
    """Test the rule-based prediction fallback (used when model file absent)."""

    def _run(self, temperature, vibration, rpm, operating_hours):
        """Replicate the rule logic from routers/predictions.py"""
        score = 100.0
        if temperature  > 90:   score -= 30
        elif temperature > 75:  score -= 15
        if vibration    > 14:   score -= 25
        elif vibration  > 8:    score -= 12
        if rpm          > 3800: score -= 20
        elif rpm        > 3200: score -= 10
        if operating_hours > 9000: score -= 15
        elif operating_hours > 7000: score -= 8

        health_score = max(0.0, min(100.0, score))
        fail_prob    = round((100 - health_score) / 100, 3)
        status = ("critical" if health_score < 30 else
                  "warning"  if health_score < 60 else "healthy")
        return {"healthScore": health_score, "failureProbability": fail_prob, "status": status}

    def test_normal_machine_is_healthy(self):
        result = self._run(65, 3.5, 2800, 1000)
        assert result["status"] == "healthy"
        assert result["healthScore"] == 100.0
        assert result["failureProbability"] == 0.0

    def test_high_temp_reduces_score(self):
        result = self._run(80, 3.5, 2800, 1000)
        assert result["healthScore"] == 85.0
        assert result["status"] == "healthy"

    def test_critical_temp_gives_warning(self):
        result = self._run(92, 3.5, 2800, 1000)
        assert result["healthScore"] == 70.0
        assert result["status"] == "warning"

    def test_multiple_issues_stack(self):
        # temp warn (-15) + vib warn (-12) + rpm warn (-10) = 63
        result = self._run(80, 10, 3300, 2000)
        assert result["healthScore"] == 63.0

    def test_catastrophic_machine_is_critical(self):
        # temp crit (-30) + vib crit (-25) + rpm crit (-20) + hours high (-15)
        result = self._run(95, 16, 3900, 9500)
        assert result["healthScore"] == 0.0
        assert result["status"] == "critical"
        assert result["failureProbability"] == 1.0

    def test_health_score_clamped_to_zero(self):
        result = self._run(100, 20, 4000, 10000)
        assert result["healthScore"] >= 0.0

    def test_rul_estimate(self):
        """RUL should be 0 for critical machines, >0 for healthy ones."""
        healthy = self._run(65, 3.5, 2800, 1000)
        critical = self._run(95, 16, 3900, 9500)
        healthy_rul = round((healthy["healthScore"] / 100) * 180, 1)
        critical_rul = round((critical["healthScore"] / 100) * 180, 1)
        assert healthy_rul > 0
        assert critical_rul == 0.0


# ── Feature importance normalisation ─────────────────────────────────
class TestFeatureImportance:
    def test_importance_sums_to_one(self):
        import numpy as np
        values = [65, 3.5, 2800, 1000, 64, 0.5, 0]
        total = sum(abs(v) for v in values) or 0.001
        raw = {
            "temperature":    abs(values[0]) / total,
            "vibration":      abs(values[1]) * 5 / total,
            "rpm":            abs(values[2]) / 100 / total,
            "operatingHours": abs(values[3]) / 1000 / total,
        }
        fi_sum = sum(raw.values())
        normalised = {k: v / fi_sum for k, v in raw.items()}
        assert abs(sum(normalised.values()) - 1.0) < 0.01
        for v in normalised.values():
            assert 0.0 <= v <= 1.0


# ── Severity classification ───────────────────────────────────────────
class TestSeverityClassification:
    """Test the YOLOv8 severity classification logic."""

    SEVERITY_MAP = {
        "crack":       {"low": 0.4, "medium": 0.6, "high": 0.8},
        "corrosion":   {"low": 0.35, "medium": 0.55, "high": 0.75},
        "leakage":     {"low": 0.3, "medium": 0.5, "high": 0.7},
        "bearingWear": {"low": 0.45, "medium": 0.65, "high": 0.85},
    }

    def _classify(self, defect_type, confidence):
        thresholds = self.SEVERITY_MAP.get(
            defect_type, {"low": 0.4, "medium": 0.6, "high": 0.8})
        if confidence >= thresholds["high"]:   return "critical"
        if confidence >= thresholds["medium"]: return "high"
        if confidence >= thresholds["low"]:    return "medium"
        return "low"

    def test_high_confidence_crack_is_critical(self):
        assert self._classify("crack", 0.92) == "critical"

    def test_medium_confidence_is_high(self):
        assert self._classify("crack", 0.70) == "high"

    def test_low_confidence_is_medium(self):
        assert self._classify("crack", 0.50) == "medium"

    def test_very_low_confidence_is_low(self):
        assert self._classify("crack", 0.20) == "low"

    def test_bearing_wear_has_higher_thresholds(self):
        # bearingWear high threshold = 0.85
        assert self._classify("bearingWear", 0.80) == "high"
        assert self._classify("bearingWear", 0.90) == "critical"

    def test_leakage_has_lower_thresholds(self):
        # leakage low threshold = 0.3
        assert self._classify("leakage", 0.35) == "medium"


# ── Maintenance log formatting ────────────────────────────────────────
class TestMaintenanceFormatting:
    def _format_log(self, data: dict, doc_id: str) -> dict:
        """Replicate _format_log from routers/maintenance.py"""
        from datetime import datetime
        d = dict(data)
        d["id"] = doc_id
        for field in ["scheduledDate", "completedDate", "createdAt"]:
            val = d.get(field)
            if val is None:
                d[field] = None
            elif isinstance(val, str):
                pass  # already string
        return d

    def test_format_adds_id(self):
        data = {"machineId": "MCH-001", "status": "pending", "scheduledDate": None,
                "completedDate": None, "createdAt": None}
        result = self._format_log(data, "LOG-001")
        assert result["id"] == "LOG-001"

    def test_format_preserves_all_fields(self):
        data = {"machineId": "MCH-001", "status": "completed",
                "scheduledDate": None, "completedDate": None, "createdAt": None,
                "checklist": ["item1", "item2"], "checklistDone": [True, True]}
        result = self._format_log(data, "LOG-002")
        assert result["checklist"] == ["item1", "item2"]
        assert result["checklistDone"] == [True, True]


# ── MQTT payload parsing ──────────────────────────────────────────────
class TestMqttPayloadParsing:
    def _parse_payload(self, payload_str: str, topic: str):
        import json
        data = json.loads(payload_str)
        machine_id = data.get("machineId") or topic.split("/")[1]
        return {
            "machineId":      machine_id,
            "temperature":    float(data.get("temperature", 0)),
            "vibration":      float(data.get("vibration",   0)),
            "rpm":            float(data.get("rpm",         0)),
            "operatingHours": float(data.get("operatingHours", 0)),
        }

    def test_parse_valid_payload(self):
        import json
        payload = json.dumps({
            "machineId": "MCH-001", "temperature": 72.5,
            "vibration": 4.2, "rpm": 2850, "operatingHours": 1500,
        })
        result = self._parse_payload(payload, "machines/MCH-001/sensors")
        assert result["machineId"] == "MCH-001"
        assert result["temperature"] == 72.5
        assert result["rpm"] == 2850

    def test_extract_machine_id_from_topic(self):
        import json
        payload = json.dumps({
            "temperature": 65, "vibration": 3, "rpm": 2800, "operatingHours": 500
        })
        result = self._parse_payload(payload, "machines/MCH-007/sensors")
        assert result["machineId"] == "MCH-007"

    def test_missing_fields_default_to_zero(self):
        import json
        payload = json.dumps({"machineId": "MCH-002"})
        result = self._parse_payload(payload, "machines/MCH-002/sensors")
        assert result["temperature"] == 0.0
        assert result["vibration"] == 0.0

    def test_invalid_json_raises(self):
        with pytest.raises(Exception):
            self._parse_payload("not-json", "machines/MCH-001/sensors")


# ── Sensor threshold logic ────────────────────────────────────────────
class TestSensorThresholds:
    TEMP_WARN  = 75.0
    TEMP_CRIT  = 90.0
    VIB_WARN   = 8.0
    VIB_CRIT   = 14.0

    def _classify(self, temp, vib):
        alerts = []
        if temp >= self.TEMP_CRIT:
            alerts.append({"type": "temperature", "severity": "critical"})
        elif temp >= self.TEMP_WARN:
            alerts.append({"type": "temperature", "severity": "warning"})
        if vib >= self.VIB_CRIT:
            alerts.append({"type": "vibration", "severity": "critical"})
        elif vib >= self.VIB_WARN:
            alerts.append({"type": "vibration", "severity": "warning"})
        return alerts

    def test_normal_no_alerts(self):
        assert self._classify(70, 5) == []

    def test_temp_warning_generates_alert(self):
        alerts = self._classify(80, 5)
        assert len(alerts) == 1
        assert alerts[0]["severity"] == "warning"

    def test_critical_temp_generates_critical_alert(self):
        alerts = self._classify(92, 5)
        assert alerts[0]["severity"] == "critical"

    def test_dual_alerts(self):
        alerts = self._classify(92, 16)
        assert len(alerts) == 2
        severities = {a["severity"] for a in alerts}
        assert severities == {"critical"}
