class AssemblyStep {
  final int stepNumber;
  final String titleEn;
  final String titleHi;
  final String descriptionEn;
  final String descriptionHi;
  final List<String> tools;
  final List<String> warnings;
  final List<String> commonMistakes;
  final String estimatedTime;
  final String icon;

  const AssemblyStep({
    required this.stepNumber,
    required this.titleEn,
    required this.titleHi,
    required this.descriptionEn,
    required this.descriptionHi,
    required this.tools,
    required this.warnings,
    required this.commonMistakes,
    required this.estimatedTime,
    required this.icon,
  });

  factory AssemblyStep.fromJson(Map<String, dynamic> json) => AssemblyStep(
        stepNumber:     json['step_number'] ?? 0,
        titleEn:        json['title_en'] ?? '',
        titleHi:        json['title_hi'] ?? '',
        descriptionEn:  json['description_en'] ?? '',
        descriptionHi:  json['description_hi'] ?? '',
        tools:          List<String>.from(json['tools'] ?? []),
        warnings:       List<String>.from(json['warnings'] ?? []),
        commonMistakes: List<String>.from(json['common_mistakes'] ?? []),
        estimatedTime:  json['estimated_time'] ?? '5 min',
        icon:           json['icon'] ?? '🔧',
      );
}

class AssemblyGuide {
  final String machineNameEn;
  final String machineNameHi;
  final String machineType;
  final String descriptionEn;
  final String descriptionHi;
  final String difficulty;
  final String totalTime;
  final List<String> requiredTools;
  final List<String> safetyPrecautions;
  final List<AssemblyStep> steps;
  final List<String> commonErrors;
  final String maintenanceTip;

  const AssemblyGuide({
    required this.machineNameEn,
    required this.machineNameHi,
    required this.machineType,
    required this.descriptionEn,
    required this.descriptionHi,
    required this.difficulty,
    required this.totalTime,
    required this.requiredTools,
    required this.safetyPrecautions,
    required this.steps,
    required this.commonErrors,
    required this.maintenanceTip,
  });

  factory AssemblyGuide.fromJson(Map<String, dynamic> json) => AssemblyGuide(
        machineNameEn:     json['machine_name_en'] ?? 'Unknown Machine',
        machineNameHi:     json['machine_name_hi'] ?? 'अज्ञात मशीन',
        machineType:       json['machine_type'] ?? 'mechanical',
        descriptionEn:     json['description_en'] ?? '',
        descriptionHi:     json['description_hi'] ?? '',
        difficulty:        json['difficulty'] ?? 'Intermediate',
        totalTime:         json['total_time'] ?? '30 min',
        requiredTools:     List<String>.from(json['required_tools'] ?? []),
        safetyPrecautions: List<String>.from(json['safety_precautions'] ?? []),
        steps:             (json['steps'] as List? ?? [])
            .map((s) => AssemblyStep.fromJson(s))
            .toList(),
        commonErrors:      List<String>.from(json['common_errors'] ?? []),
        maintenanceTip:    json['maintenance_tip'] ?? '',
      );
}
