"""
PredictX — XGBoost Failure Prediction Training Pipeline
=========================================================
Run: python train_xgboost.py

Outputs:
  ml/xgboost_model.json  — production model file
  ml/model_report.txt    — evaluation metrics
"""

import numpy as np
import pandas as pd
import xgboost as xgb
from sklearn.model_selection import train_test_split, StratifiedKFold, cross_val_score
from sklearn.preprocessing import StandardScaler
from sklearn.metrics import (
    classification_report, confusion_matrix, roc_auc_score
)
import os, json
from datetime import datetime

# ── Config ────────────────────────────────────────────────────────────
RANDOM_SEED  = 42
N_SAMPLES    = 10_000
MODEL_PATH   = "ml/xgboost_model.json"
REPORT_PATH  = "ml/model_report.txt"
os.makedirs("ml", exist_ok=True)

FEATURES = [
    "temperature", "vibration", "rpm", "operatingHours",
    "tempRollingMean", "vibRollingStd", "rpmDeviation",
]

np.random.seed(RANDOM_SEED)

# ── Synthetic dataset generation ──────────────────────────────────────
def generate_dataset(n: int = N_SAMPLES) -> pd.DataFrame:
    """
    Generate realistic sensor readings with three health classes:
      0 = Healthy  (health score 70-100)
      1 = Warning  (health score 30-70)
      2 = Critical (health score 0-30)
    """
    rows = []

    for _ in range(n):
        health_class = np.random.choice([0, 1, 2], p=[0.55, 0.30, 0.15])

        if health_class == 0:
            temperature    = np.random.normal(65, 8)
            vibration      = np.random.normal(3.5, 1.2)
            rpm            = np.random.normal(2800, 120)
            operating_hours = np.random.uniform(0, 5000)
        elif health_class == 1:
            temperature    = np.random.normal(78, 7)
            vibration      = np.random.normal(9.5, 2.5)
            rpm            = np.random.normal(3100, 200)
            operating_hours = np.random.uniform(3000, 8000)
        else:
            temperature    = np.random.normal(92, 6)
            vibration      = np.random.normal(15.0, 3.0)
            rpm            = np.random.normal(3500, 300)
            operating_hours = np.random.uniform(7000, 12000)

        # Derived / rolling features (add realistic noise)
        temp_rolling_mean  = temperature + np.random.normal(0, 3)
        vib_rolling_std    = vibration * 0.15 + abs(np.random.normal(0, 0.5))
        rpm_deviation      = rpm - 2800 + np.random.normal(0, 50)

        rows.append({
            "temperature":    max(20, min(130, temperature)),
            "vibration":      max(0, min(30, vibration)),
            "rpm":            max(0, min(5000, rpm)),
            "operatingHours": max(0, operating_hours),
            "tempRollingMean": temp_rolling_mean,
            "vibRollingStd":   vib_rolling_std,
            "rpmDeviation":    rpm_deviation,
            "label":          health_class,
        })

    df = pd.DataFrame(rows)
    # Add 5% label noise (real world is messy)
    noise_mask = np.random.random(len(df)) < 0.05
    df.loc[noise_mask, "label"] = np.random.randint(0, 3, noise_mask.sum())
    return df

# ── Training ──────────────────────────────────────────────────────────
def train():
    print("📊 Generating synthetic dataset…")
    df = generate_dataset()
    print(f"   Samples: {len(df)}  |  Classes: {df['label'].value_counts().to_dict()}")

    X = df[FEATURES]
    y = df["label"]

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=RANDOM_SEED, stratify=y
    )

    # Scale features
    scaler = StandardScaler()
    X_train_s = scaler.fit_transform(X_train)
    X_test_s  = scaler.transform(X_test)

    print("\n🤖 Training XGBoost model…")
    model = xgb.XGBClassifier(
        n_estimators        = 300,
        max_depth           = 6,
        learning_rate       = 0.05,
        subsample           = 0.8,
        colsample_bytree    = 0.8,
        min_child_weight    = 3,
        gamma               = 0.1,
        reg_alpha           = 0.1,
        reg_lambda          = 1.0,
        use_label_encoder   = False,
        eval_metric         = "mlogloss",
        random_state        = RANDOM_SEED,
        n_jobs              = -1,
        early_stopping_rounds = 20,
    )

    model.fit(
        X_train_s, y_train,
        eval_set=[(X_test_s, y_test)],
        verbose=50,
    )

    # ── Evaluation ────────────────────────────────────────────────────
    print("\n📈 Evaluating…")
    y_pred  = model.predict(X_test_s)
    y_proba = model.predict_proba(X_test_s)

    report = classification_report(
        y_test, y_pred,
        target_names=["Healthy", "Warning", "Critical"]
    )
    cm      = confusion_matrix(y_test, y_pred)
    auc_ovr = roc_auc_score(y_test, y_proba, multi_class="ovr", average="macro")

    # Cross-validation
    cv_scores = cross_val_score(
        xgb.XGBClassifier(n_estimators=200, max_depth=6, learning_rate=0.05,
                          use_label_encoder=False, eval_metric="mlogloss"),
        X_train_s, y_train, cv=5, scoring="f1_macro"
    )

    # Feature importance
    fi = dict(zip(FEATURES, model.feature_importances_))

    print(report)
    print(f"Confusion Matrix:\n{cm}")
    print(f"AUC-ROC (OvR): {auc_ovr:.4f}")
    print(f"CV F1 Macro:   {cv_scores.mean():.4f} ± {cv_scores.std():.4f}")

    # ── Save model ────────────────────────────────────────────────────
    model.save_model(MODEL_PATH)
    print(f"\n✅ Model saved: {MODEL_PATH}")

    # ── Save report ───────────────────────────────────────────────────
    with open(REPORT_PATH, "w") as f:
        f.write(f"PredictX XGBoost Training Report\n")
        f.write(f"Generated: {datetime.now().isoformat()}\n")
        f.write(f"{'='*50}\n\n")
        f.write(f"Dataset size: {len(df)} samples\n")
        f.write(f"Train/Test split: 80/20\n\n")
        f.write(f"Classification Report:\n{report}\n")
        f.write(f"Confusion Matrix:\n{cm}\n\n")
        f.write(f"AUC-ROC (OvR macro): {auc_ovr:.4f}\n")
        f.write(f"CV F1 Macro: {cv_scores.mean():.4f} ± {cv_scores.std():.4f}\n\n")
        f.write(f"Feature Importance:\n")
        for feat, imp in sorted(fi.items(), key=lambda x: -x[1]):
            f.write(f"  {feat:<20} {imp:.4f}\n")

    print(f"📄 Report saved: {REPORT_PATH}")
    return model

if __name__ == "__main__":
    train()
