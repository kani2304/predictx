"""
PredictX — YOLOv8 Defect Detection Training Pipeline
=====================================================
Trains YOLOv8 to detect:
  0: crack
  1: corrosion
  2: leakage
  3: bearingWear
  4: misalignment
  5: beltDamage

Dataset structure expected at training_data/defects/:
  images/train/*.jpg
  images/val/*.jpg
  labels/train/*.txt   (YOLO format)
  labels/val/*.txt

Run: python train_yolov8.py
"""

import os
import yaml
import shutil
from pathlib import Path

# ── Dataset YAML ──────────────────────────────────────────────────────
DATASET_CONFIG = {
    "path":    str(Path("training_data/defects").resolve()),
    "train":   "images/train",
    "val":     "images/val",
    "nc":      6,
    "names":   ["crack", "corrosion", "leakage", "bearingWear", "misalignment", "beltDamage"],
}

YAML_PATH = "training_data/defects.yaml"
MODEL_OUT  = "ml/yolov8_defect.pt"

os.makedirs("training_data/defects/images/train", exist_ok=True)
os.makedirs("training_data/defects/images/val",   exist_ok=True)
os.makedirs("training_data/defects/labels/train", exist_ok=True)
os.makedirs("training_data/defects/labels/val",   exist_ok=True)
os.makedirs("ml", exist_ok=True)

def write_dataset_yaml():
    with open(YAML_PATH, "w") as f:
        yaml.dump(DATASET_CONFIG, f, default_flow_style=False)
    print(f"✅ Dataset YAML written: {YAML_PATH}")

def train():
    try:
        from ultralytics import YOLO
    except ImportError:
        print("❌ ultralytics not installed. Run: pip install ultralytics")
        return

    write_dataset_yaml()

    print("🤖 Initialising YOLOv8m pretrained model…")
    model = YOLO("yolov8m.pt")  # medium — good accuracy / speed tradeoff

    print("🏋️  Starting training…")
    results = model.train(
        data         = YAML_PATH,
        epochs       = 100,
        imgsz        = 640,
        batch        = 16,
        lr0          = 0.01,
        lrf          = 0.01,
        momentum     = 0.937,
        weight_decay = 0.0005,
        warmup_epochs = 3,
        augment      = True,
        mosaic       = 1.0,
        mixup        = 0.1,
        degrees      = 10.0,
        fliplr       = 0.5,
        scale        = 0.5,
        hsv_h        = 0.015,
        hsv_s        = 0.7,
        hsv_v        = 0.4,
        patience     = 20,
        device       = 0,     # GPU; use 'cpu' if no CUDA
        workers      = 4,
        project      = "runs/defect",
        name         = "v1",
        exist_ok     = True,
        plots        = True,
        save         = True,
        save_period  = 10,
        val          = True,
        conf         = 0.25,
        iou          = 0.7,
    )

    # Copy best weights to ml/
    best = Path("runs/defect/v1/weights/best.pt")
    if best.exists():
        shutil.copy(best, MODEL_OUT)
        print(f"✅ Best model saved: {MODEL_OUT}")
    else:
        print("⚠️  Training complete but best.pt not found. Check runs/defect/v1/")

    # Validate
    print("\n📊 Running validation…")
    metrics = model.val()
    print(f"mAP50:    {metrics.box.map50:.4f}")
    print(f"mAP50-95: {metrics.box.map:.4f}")

    with open("ml/yolo_report.txt", "w") as f:
        f.write(f"YOLOv8 Defect Detection Report\n")
        f.write(f"{'='*40}\n")
        f.write(f"mAP50:    {metrics.box.map50:.4f}\n")
        f.write(f"mAP50-95: {metrics.box.map:.4f}\n")
        f.write(f"Classes:  {DATASET_CONFIG['names']}\n")
    print("📄 Report saved: ml/yolo_report.txt")

def create_sample_annotations():
    """
    Helper: generate placeholder YOLO annotation files for testing.
    Replace with real annotated data from Roboflow or CVAT.
    """
    import random
    classes = list(range(6))
    for split in ["train", "val"]:
        n = 100 if split == "train" else 20
        for i in range(n):
            label_path = f"training_data/defects/labels/{split}/img_{i:04d}.txt"
            with open(label_path, "w") as f:
                # Random 1-3 detections per image
                for _ in range(random.randint(1, 3)):
                    cls = random.choice(classes)
                    cx  = round(random.uniform(0.2, 0.8), 4)
                    cy  = round(random.uniform(0.2, 0.8), 4)
                    w   = round(random.uniform(0.1, 0.4), 4)
                    h   = round(random.uniform(0.1, 0.4), 4)
                    f.write(f"{cls} {cx} {cy} {w} {h}\n")
    print("✅ Sample annotations created (replace with real data!)")

if __name__ == "__main__":
    import sys
    if "--sample" in sys.argv:
        create_sample_annotations()
    else:
        train()
