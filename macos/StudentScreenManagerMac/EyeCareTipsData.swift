import Foundation

enum EyeCareTipsData {
    static func allTips() -> [EyeCareTip] {
        [
            EyeCareTip(id: 1, text: "读书写字坐端正，一尺一寸一拳头。", icon: "figure.child", minGradeBand: GradeBands.kindergarten, maxGradeBand: GradeBands.primaryUpper, category: "posture"),
            EyeCareTip(id: 2, text: "不用脏手揉眼睛，细菌跑进眼生病。", icon: "hand.raised", minGradeBand: GradeBands.kindergarten, maxGradeBand: GradeBands.primaryLower, category: "hygiene"),
            EyeCareTip(id: 3, text: "看书写字时，光线要从左前方照过来哦。", icon: "lightbulb", minGradeBand: GradeBands.primaryLower, maxGradeBand: GradeBands.juniorHigh, category: "environment"),
            EyeCareTip(id: 4, text: "20-20-20法则：每看屏幕20分钟，远眺20英尺外20秒。", icon: "clock.arrow.circlepath", minGradeBand: GradeBands.primaryLower, maxGradeBand: GradeBands.seniorHigh, category: "rest"),
            EyeCareTip(id: 5, text: "多吃胡萝卜和蓝莓，眼睛喜欢这些食物。", icon: "carrot", minGradeBand: GradeBands.kindergarten, maxGradeBand: GradeBands.juniorHigh, category: "nutrition"),
            EyeCareTip(id: 6, text: "每天户外活动2小时，能有效预防近视。", icon: "sun.max", minGradeBand: GradeBands.kindergarten, maxGradeBand: GradeBands.seniorHigh, category: "outdoor"),
            EyeCareTip(id: 7, text: "长时间看屏幕会减少眨眼次数，记得多眨眼。", icon: "eye", minGradeBand: GradeBands.primaryUpper, maxGradeBand: GradeBands.seniorHigh, category: "rest"),
            EyeCareTip(id: 8, text: "过强的蓝光会损伤视网膜黄斑区，开启护眼模式吧。", icon: "iphone.rear.camera", minGradeBand: GradeBands.juniorHigh, maxGradeBand: GradeBands.seniorHigh, category: "environment"),
            EyeCareTip(id: 9, text: "近视不可逆，但科学用眼可以延缓度数加深。", icon: "eye.trianglebadge.exclamationmark", minGradeBand: GradeBands.primaryUpper, maxGradeBand: GradeBands.seniorHigh, category: "knowledge"),
            EyeCareTip(id: 10, text: "写作业每40分钟，休息10分钟看远方。", icon: "timer", minGradeBand: GradeBands.primaryLower, maxGradeBand: GradeBands.juniorHigh, category: "rest"),
            EyeCareTip(id: 11, text: "不要在晃动的车上看书，会加重眼睛负担。", icon: "bus", minGradeBand: GradeBands.primaryUpper, maxGradeBand: GradeBands.seniorHigh, category: "environment"),
            EyeCareTip(id: 12, text: "保持充足的睡眠，眼睛也需要休息和修复。", icon: "bed.double", minGradeBand: GradeBands.kindergarten, maxGradeBand: GradeBands.seniorHigh, category: "rest"),
            EyeCareTip(id: 13, text: "看屏幕时保持50-70厘米的距离，相当于一臂之长。", icon: "ruler", minGradeBand: GradeBands.primaryLower, maxGradeBand: GradeBands.seniorHigh, category: "posture"),
            EyeCareTip(id: 14, text: "定期检查视力，早发现早干预是关键。", icon: "stethoscope", minGradeBand: GradeBands.primaryLower, maxGradeBand: GradeBands.seniorHigh, category: "health"),
            EyeCareTip(id: 15, text: "睫状肌疲劳是导致近视的主要原因，远眺能放松睫状肌。", icon: "figure.cooldown", minGradeBand: GradeBands.juniorHigh, maxGradeBand: GradeBands.seniorHigh, category: "knowledge"),
            EyeCareTip(id: 16, text: "不要在关灯后躺着看手机，容易引发青光眼。", icon: "moon", minGradeBand: GradeBands.juniorHigh, maxGradeBand: GradeBands.seniorHigh, category: "environment"),
            EyeCareTip(id: 17, text: "视力下降不一定都是近视，也可能是视疲劳引起的假性近视。", icon: "questionmark.circle", minGradeBand: GradeBands.juniorHigh, maxGradeBand: GradeBands.seniorHigh, category: "knowledge"),
            EyeCareTip(id: 18, text: "看电视距离应为屏幕对角线的5-7倍。", icon: "tv", minGradeBand: GradeBands.kindergarten, maxGradeBand: GradeBands.primaryUpper, category: "posture"),
        ]
    }

    static func tips(for gradeBand: String) -> [EyeCareTip] {
        allTips().filter { tip in
            let gradeIndex = GradeBands.all.firstIndex(of: gradeBand) ?? 0
            let minIndex = GradeBands.all.firstIndex(of: tip.minGradeBand) ?? 0
            let maxIndex = GradeBands.all.firstIndex(of: tip.maxGradeBand) ?? (GradeBands.all.count - 1)
            return gradeIndex >= minIndex && gradeIndex <= maxIndex
        }
    }
}
