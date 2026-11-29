import Foundation

let LQ = "\u{201C}"
let RQ = "\u{201D}"

enum QuestionSeedBank {
    static let importedQuestionBankVersion = "congcong-v1.8.3-2026-11-28"
    static let fallbackQuestionBankVersion = "builtin-fallback-v1"

    private static let importedQuestions: [QuestionItem] = loadImportedQuestions()

    static var importedQuestionCount: Int {
        importedQuestions.count
    }

    static var questionBankVersion: String {
        importedQuestions.isEmpty ? fallbackQuestionBankVersion : importedQuestionBankVersion
    }

    static func createSeeds() -> [QuestionItem] {
        let fallback = createFallbackSeeds()
        guard !importedQuestions.isEmpty else { return fallback }

        // The imported repository covers primary school only. Keep the existing
        // kindergarten/junior-high/senior-high questions as clearly local fallback content.
        let nonPrimaryFallback = fallback.filter {
            $0.gradeBand == GradeBands.kindergarten ||
            $0.gradeBand == GradeBands.juniorHigh ||
            $0.gradeBand == GradeBands.seniorHigh
        }
        return importedQuestions + nonPrimaryFallback
    }

    static func createFallbackSeeds() -> [QuestionItem] {
        var items: [QuestionItem] = []

        // ===== Kindergarten (30) =====
        // Chinese
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.easy, "kg-cn-e-01", "\(LQ)山\(RQ)字共有几画？", ["2", "3", "4", "5"], 1, "想想每一笔怎么写。", "\(LQ)山\(RQ)字共有 3 画。")
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.easy, "kg-cn-e-02", "\(LQ)大\(RQ)字的拼音是什么？", ["da", "de", "di", "do"], 0, "和\(LQ)小\(RQ)相反。", "\(LQ)大\(RQ)的拼音是 d\u{0101}。")
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.easy, "kg-cn-e-03", "下列哪个字是上下结构？", ["明", "花", "星", "林"], 2, "上面一个\(LQ)日\(RQ)，下面一个\(LQ)生\(RQ)。", "\(LQ)星\(RQ)是上下结构。")
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.easy, "kg-cn-e-04", "\(LQ)水\(RQ)字的拼音是什么？", ["fei", "shui", "sui", "shui"], 1, "可以喝的东西。", "\(LQ)水\(RQ)的拼音是 shu\u{01d}。")
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.medium, "kg-cn-m-01", "下列词语中，表示颜色的是？", ["跑", "红", "吃", "睡"], 1, "和彩虹有关。", "\(LQ)红\(RQ)是一种颜色。")
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.medium, "kg-cn-m-02", "\(LQ)上\(RQ)的反义词是？", ["左", "下", "右", "前"], 1, "和方向有关。", "\(LQ)上\(RQ)的反义词是\(LQ)下\(RQ)。")
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.medium, "kg-cn-m-03", "\(LQ)天\(RQ)字共有几画？", ["3", "4", "5", "6"], 1, "先写一横，再写一大。", "\(LQ)天\(RQ)字共有 4 画。")
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.medium, "kg-cn-m-04", "下面哪个字的拼音以 g 开头？", ["飞", "高", "花", "蓝"], 1, "\(LQ)高\(RQ)的拼音 g\u{0101}o。", "\(LQ)高\(RQ)的拼音是 g\u{0101}o。")
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.hard, "kg-cn-h-01", "\(LQ)口\(RQ)字加两笔可以变成哪个字？", ["田", "日", "只", "石"], 3, "加一撇一捺。", "\(LQ)口\(RQ)加一撇一捺是\(LQ)石\(RQ)。")
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.hard, "kg-cn-h-02", "\(LQ)日\(RQ)字加一笔不能变成哪个字？", ["目", "田", "白", "电"], 1, "田需要加不止一笔。", "\(LQ)田\(RQ)需要加不止一笔。")

        // Math
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.easy, "kg-math-e-01", "2 + 3 = ?", ["4", "5", "6", "7"], 1, "从 2 往后数 3 个数。", "2 + 3 = 5。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.easy, "kg-math-e-02", "5 - 2 = ?", ["2", "3", "4", "5"], 1, "从 5 往前数 2 个数。", "5 - 2 = 3。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.easy, "kg-math-e-03", "哪个数字最大？", ["3", "7", "2", "5"], 1, "比一比大小。", "7 最大。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.easy, "kg-math-e-04", "4 + 1 = ?", ["3", "4", "5", "6"], 2, "从 4 往后数 1。", "4 + 1 = 5。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.medium, "kg-math-m-01", "3 + 4 = ?", ["5", "6", "7", "8"], 2, "从 3 往后数 4 个数。", "3 + 4 = 7。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.medium, "kg-math-m-02", "一个苹果切成两半，你有几块？", ["1", "2", "3", "4"], 1, "切一刀变成几块？", "一个苹果切成两半，有 2 块。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.medium, "kg-math-m-03", "6 - 3 = ?", ["2", "3", "4", "5"], 1, "从 6 往前数 3。", "6 - 3 = 3。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.medium, "kg-math-m-04", "10 比 7 多几？", ["2", "3", "4", "5"], 1, "用减法。", "10 - 7 = 3。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.hard, "kg-math-h-01", "小明有 3 个苹果，妈妈又给了他 2 个，现在有几个？", ["3", "4", "5", "6"], 2, "用加法计算。", "3 + 2 = 5。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.hard, "kg-math-h-02", "盘子里有 8 颗糖，吃了 3 颗，还剩几颗？", ["3", "4", "5", "6"], 2, "用减法计算。", "8 - 3 = 5 颗。")

        // English
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.easy, "kg-en-e-01", "What does \(LQ)cat\(RQ) mean?", ["狗", "猫", "鸟", "鱼"], 1, "它会喵喵叫。", "cat 的意思是猫。")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.easy, "kg-en-e-02", "What does \(LQ)dog\(RQ) mean?", ["猫", "狗", "猪", "牛"], 1, "它会汪汪叫。", "dog 的意思是狗。")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.easy, "kg-en-e-03", "What is \(LQ)apple\(RQ)?", ["香蕉", "苹果", "橘子", "西瓜"], 1, "一种红色的水果。", "apple 是苹果。")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.medium, "kg-en-m-01", "下面哪个是太阳的英文？", ["moon", "star", "sun", "sky"], 2, "白天在天上发光。", "sun 是太阳。")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.medium, "kg-en-m-02", "How many legs does a cat have?", ["2", "3", "4", "5"], 2, "数一数猫的腿。", "A cat has 4 legs.")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.medium, "kg-en-m-03", "What color is the sky?", ["Red", "Blue", "Green", "Yellow"], 1, "抬头看看上面。", "The sky is blue.")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.medium, "kg-en-m-04", "What does \(LQ)fish\(RQ) mean?", ["猫", "鸟", "鱼", "狗"], 2, "在水里游的动物。", "fish 意思是鱼。")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.hard, "kg-en-h-01", "下面哪个是\(LQ)我喜欢苹果\(RQ)的正确英文？", ["I like apple", "I likes apple", "Me like apple", "I liking apple"], 0, "I 后面用原形动词。", "I like apple.")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.hard, "kg-en-h-02", "How do you say \(LQ)再见\(RQ) in English?", ["Hello", "Goodbye", "Thank you", "Sorry"], 1, "告别时说的话。", "Goodbye 是再见。")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.hard, "kg-en-h-03", "\(LQ)This is a book\(RQ) means?", ["这是一支笔", "这是一本书", "那是一本书", "这是一把尺子"], 1, "this = 这，book = 书。", "This is a book = 这是一本书。")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.hard, "kg-en-h-04", "What does \(LQ)happy\(RQ) mean?", ["伤心的", "快乐的", "生气的", "害怕的"], 1, "和开心有关。", "happy 意思是快乐的。")

        // Kindergarten extra questions
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.easy, "kg-cn-e-05", "\(LQ)人\(RQ)字有几画？", ["1", "2", "3", "4"], 1, "一撇一捺。", "\(LQ)人\(RQ)字有 2 画。")
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.easy, "kg-cn-e-06", "\(LQ)火\(RQ)字拼音开头字母是什么？", ["f", "h", "p", "t"], 1, "和\(LQ)花\(RQ)的拼音开头一样。", "\(LQ)火\(RQ)的拼音是 hu\u{01d}，开头是 h。")
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.medium, "kg-cn-m-05", "\(LQ)多\(RQ)的反义词是？", ["少", "大", "重", "长"], 0, "和数量的多少有关。", "\(LQ)多\(RQ)的反义词是\(LQ)少\(RQ)。")
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.medium, "kg-cn-m-06", "\(LQ)云\(RQ)字是什么结构？", ["上下", "左右", "独体", "半包围"], 0, "上面一横，下面去。", "\(LQ)云\(RQ)是上下结构。")
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.hard, "kg-cn-h-03", "\(LQ)木\(RQ)字加一笔可以变成哪个字？", ["本", "禾", "术", "未"], 0, "加一横在下面。", "\(LQ)木\(RQ)加一横在下面是\(LQ)本\(RQ)。")
        add(&items, GradeBands.kindergarten, Subjects.chinese, Difficulties.hard, "kg-cn-h-04", "\(LQ)十\(RQ)字加一笔不能变成哪个字？", ["千", "土", "干", "大"], 3, "想想加一笔能变成什么。", "\(LQ)十\(RQ)加一笔不能直接变成\(LQ)大\(RQ)。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.easy, "kg-math-e-05", "把 6 个苹果分给 3 个小朋友，每人几个？", ["1", "2", "3", "4"], 1, "平均分。", "6 \u{00f7} 3 = 2。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.easy, "kg-math-e-06", "0 + 9 = ?", ["0", "7", "8", "9"], 3, "0 加任何数等于它本身。", "0 + 9 = 9。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.medium, "kg-math-m-05", "5 + 6 = ?", ["10", "11", "12", "13"], 1, "凑十法,5+5=10，再加1。", "5 + 6 = 11。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.medium, "kg-math-m-06", "7 - 0 = ?", ["0", "6", "7", "8"], 2, "任何数减 0 等于它本身。", "7 - 0 = 7。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.hard, "kg-math-h-03", "小华有 5 颗糖，姐姐比小华多 3 颗，两人一共有几颗？", ["8", "11", "13", "16"], 2, "先算姐姐的再算总数。", "姐姐有 5+3=8，共有 5+8=13 颗。")
        add(&items, GradeBands.kindergarten, Subjects.math, Difficulties.hard, "kg-math-h-04", "树上有 9 只鸟，飞走了 4 只，又飞来了 2 只，现在有几只？", ["5", "7", "9", "11"], 1, "先减后加。", "9 - 4 + 2 = 7 只。")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.easy, "kg-en-e-04", "What does \(LQ)bird\(RQ) mean?", ["狗", "猫", "鱼", "鸟"], 3, "在天上飞的动物。", "bird 的意思是鸟。")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.easy, "kg-en-e-05", "What does \(LQ)mom\(RQ) mean?", ["爸爸", "妈妈", "爷爷", "奶奶"], 1, "最亲的人之一。", "mom 是妈妈。")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.medium, "kg-en-m-05", "What does \(LQ)water\(RQ) mean?", ["火", "土", "水", "风"], 2, "可以喝的液体。", "water 是水。")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.medium, "kg-en-m-06", "How many fingers do you have on one hand?", ["3", "4", "5", "6"], 2, "数一数你的手指头。", "One hand has 5 fingers.")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.hard, "kg-en-h-05", "\(LQ)How old are you?\(RQ) means?", ["你好吗？", "你叫什么？", "你几岁了？", "你从哪里来？"], 2, "问年龄的句型。", "How old are you? 是问年龄。")
        add(&items, GradeBands.kindergarten, Subjects.english, Difficulties.hard, "kg-en-h-06", "下面哪个是\(LQ)我会唱歌\(RQ)的正确英文？", ["I can sing", "I can sings", "I can singing", "I can sang"], 0, "can 后面用动词原形。", "I can sing.")

        // ===== Primary Lower (40) =====
        // Chinese
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.easy, "pl-cn-e-01", "下面哪个字读音是 shu\u{01d}？", ["火", "水", "木", "土"], 1, "和喝的东西有关。", "水的拼音是 shu\u{01d}。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.easy, "pl-cn-e-02", "\(LQ)妈\(RQ)字由哪两个字组成？", ["女和马", "女和妈", "女和吗", "女和码"], 0, "左边一个\(LQ)女\(RQ)，右边一个\(LQ)马\(RQ)。", "\(LQ)妈\(RQ)由\(LQ)女\(RQ)和\(LQ)马\(RQ)组成。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.easy, "pl-cn-e-03", "下列哪个是量词的正确搭配？", ["一匹马", "一只马", "一个马", "一条马"], 0, "马用\(LQ)匹\(RQ)来形容。", "一匹马。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.easy, "pl-cn-e-04", "\(LQ)花\(RQ)字的部首是什么？", ["草字头", "单人旁", "三点水", "提手旁"], 0, "上面是草字头。", "\(LQ)花\(RQ)的部首是草字头。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.easy, "pl-cn-e-05", "\(LQ)明\(RQ)字由哪两个独体字组成？", ["日和月", "日和山", "月和土", "日和水"], 0, "左边日右边月。", "\(LQ)明\(RQ)由\(LQ)日\(RQ)和\(LQ)月\(RQ)组成。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.medium, "pl-cn-m-01", "\(LQ)高兴\(RQ)的反义词更接近哪一个？", ["快乐", "难过", "明亮", "认真"], 1, "想一想意思相反。", "\(LQ)高兴\(RQ)的反义词更接近\(LQ)难过\(RQ)。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.medium, "pl-cn-m-02", "\(LQ)春眠不觉晓\(RQ)的下一句是什么？", ["处处闻啼鸟", "春风吹又生", "粒粒皆辛苦", "更上一层楼"], 0, "孟浩然的《春晓》。", "下一句是\(LQ)处处闻啼鸟\(RQ)。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.medium, "pl-cn-m-03", "下列词语中，属于ABB式的是？", ["高高兴兴", "红彤彤", "大大方方", "明明白白"], 1, "两个一样的字在末尾。", "\(LQ)红彤彤\(RQ)是 ABB 式。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.medium, "pl-cn-m-04", "\(LQ)小\(RQ)的反义词是？", ["少", "大", "短", "轻"], 1, "和大相反。", "\(LQ)小\(RQ)的反义词是\(LQ)大\(RQ)。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.medium, "pl-cn-m-05", "\(LQ)头\(RQ)字的笔画顺序最后两笔是？", ["横和撇", "撇和点", "点和撇", "撇和竖"], 1, "先写两点再写大。", "最后是撇和点。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.hard, "pl-cn-h-01", "\(LQ)举头望明月\(RQ)的下一句是什么？", ["低头思故乡", "疑是地上霜", "春风吹又生", "粒粒皆辛苦"], 0, "李白的《静夜思》。", "下一句是\(LQ)低头思故乡\(RQ)。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.hard, "pl-cn-h-02", "下列哪个成语中含有数字？", ["亡羊补牢", "三心二意", "守株待兔", "画龙点睛"], 1, "成语中有两个数字。", "\(LQ)三心二意\(RQ)含有三和二。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.hard, "pl-cn-h-03", "\(LQ)粒粒皆辛苦\(RQ)出自哪首古诗？", ["《悯农》", "《春晓》", "《静夜思》", "《登鹳雀楼》"], 0, "李绅的诗。", "出自李绅的《悯农》。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.hard, "pl-cn-h-04", "下列句子中，标点符号使用正确的是？", ["你吃饭了吗？", "你吃饭了吗。", "你吃饭了吗！", "你吃饭了吗，" ], 0, "疑问句用问号。", "疑问句末尾应该用问号。")

        // Math
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.easy, "pl-math-e-01", "8 - 3 = ?", ["4", "5", "6", "7"], 1, "从 8 往前数 3 个数。", "8 - 3 = 5。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.easy, "pl-math-e-02", "4 \u{00d7} 3 = ?", ["7", "10", "12", "15"], 2, "4+4+4 是多少？", "4 \u{00d7} 3 = 12。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.easy, "pl-math-e-03", "下面哪个数是偶数？", ["3", "5", "7", "8"], 3, "能被 2 整除。", "8 是偶数。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.easy, "pl-math-e-04", "9 + 6 = ?", ["13", "14", "15", "16"], 2, "凑十法。", "9 + 6 = 15。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.easy, "pl-math-e-05", "20 - 7 = ?", ["11", "12", "13", "14"], 2, "从 20 向前数 7。", "20 - 7 = 13。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.medium, "pl-math-m-01", "一个长方形长 6 厘米，宽 2 厘米，周长是多少？", ["8 厘米", "12 厘米", "16 厘米", "24 厘米"], 2, "周长是两条长和两条宽的总和。", "(6 + 2) \u{00d7} 2 = 16。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.medium, "pl-math-m-02", "12 \u{00f7} 4 = ?", ["2", "3", "4", "6"], 1, "12 平均分成 4 份。", "12 \u{00f7} 4 = 3。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.medium, "pl-math-m-03", "100 厘米等于多少米？", ["1 米", "10 米", "100 米", "1000 米"], 0, "厘米和米的进率是 100。", "100 厘米 = 1 米。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.medium, "pl-math-m-04", "7 \u{00d7} 8 = ?", ["48", "54", "56", "64"], 2, "想想乘法口诀。", "七八五十六。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.medium, "pl-math-m-05", "半小时等于多少分钟？", ["30", "45", "60", "90"], 0, "1 小时 = 60 分钟。", "半小时 = 30 分钟。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.hard, "pl-math-h-01", "小明有 15 颗糖，分给 3 个小朋友，每人分几颗？", ["3", "4", "5", "6"], 2, "用除法计算。", "15 \u{00f7} 3 = 5 颗。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.hard, "pl-math-h-02", "一本书有 36 页，小红每天看 6 页，几天看完？", ["4", "5", "6", "7"], 2, "用除法。", "36 \u{00f7} 6 = 6 天。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.hard, "pl-math-h-03", "一根绳子长 18 米，剪成 3 段一样长，每段几米？", ["3", "4", "5", "6"], 3, "平均分用除法。", "18 \u{00f7} 3 = 6 米。")

        // English
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.easy, "pl-en-e-01", "What does \(LQ)book\(RQ) mean?", ["书", "桌子", "苹果", "学校"], 0, "上学会用到。", "book 的意思是书。")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.easy, "pl-en-e-02", "What number is \(LQ)one\(RQ)?", ["2", "3", "1", "4"], 2, "最小的正整数。", "one 是 1。")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.easy, "pl-en-e-03", "下面哪个是蓝色的英文？", ["red", "blue", "green", "yellow"], 1, "天空的颜色。", "blue 是蓝色。")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.easy, "pl-en-e-04", "What does \(LQ)school\(RQ) mean?", ["家", "学校", "医院", "公园"], 1, "上学的地方。", "school 是学校。")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.easy, "pl-en-e-05", "\(LQ)Good morning\(RQ) means?", ["下午好", "晚上好", "早上好", "你好"], 2, "上午见面说的话。", "Good morning 是早上好。")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.medium, "pl-en-m-01", "Which one is a color?", ["red", "run", "book", "jump"], 0, "它是一种颜色。", "red 是颜色。")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.medium, "pl-en-m-02", "What does \(LQ)I am a student\(RQ) mean?", ["我是一名老师", "我是一名学生", "你是一名学生", "他是一名学生"], 1, "I = 我，student = 学生。", "I am a student = 我是一名学生。")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.medium, "pl-en-m-03", "What color is grass?", ["Red", "Blue", "Green", "Yellow"], 2, "草的颜色。", "The grass is green.")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.medium, "pl-en-m-04", "\(LQ)Thank you\(RQ) means?", ["对不起", "请", "谢谢你", "不客气"], 2, "别人帮了你要说什么？", "Thank you 谢谢你。")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.hard, "pl-en-h-01", "What is the plural of \(LQ)apple\(RQ)?", ["apples", "apple", "appleses", "appling"], 0, "加 s。", "apple 的复数是 apples。")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.hard, "pl-en-h-02", "Choose: ____ are you? I am fine.", ["What", "How", "Where", "Who"], 1, "问候用语。", "How are you? 用于问候。")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.hard, "pl-en-h-03", "\(LQ)She is a teacher\(RQ) means?", ["他是一名老师", "她是一名老师", "她是一名学生", "他是一名医生"], 1, "She = 她，teacher = 老师。", "She is a teacher = 她是一名老师。")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.hard, "pl-en-h-04", "What is the plural of \(LQ)box\(RQ)?", ["boxs", "boxes", "box", "boxing"], 1, "加 es。", "box 的复数是 boxes。")

        // Primary Lower extra questions
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.easy, "pl-cn-e-06", "\(LQ)早\(RQ)字由哪两个字组成？", ["日和十", "日和早", "日和草", "日和牛"], 0, "太阳在十字上面。", "\(LQ)早\(RQ)由\(LQ)日\(RQ)和\(LQ)十\(RQ)组成。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.medium, "pl-cn-m-06", "\(LQ)鸦\(RQ)字的部首是什么？", ["牙", "鸟", "牙字旁", "鸟字旁"], 1, "右边是鸟。", "\(LQ)鸦\(RQ)的偏旁是鸟字旁。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.hard, "pl-cn-h-05", "\(LQ)白毛浮绿水，红掌拨清波\(RQ)描写的是什么动物？", ["鸡", "鸭", "鹅", "鱼"], 2, "骆宾王的诗。", "出自骆宾王的《咏鹅》。")
        add(&items, GradeBands.primaryLower, Subjects.chinese, Difficulties.hard, "pl-cn-h-06", "下列哪个字的笔顺规则是先撇后捺？", ["十", "八", "口", "田"], 1, "先写撇再写捺。", "\(LQ)八\(RQ)的笔顺是先撇后捺。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.easy, "pl-math-e-06", "50 + 30 = ?", ["60", "70", "80", "90"], 2, "十位相加。", "50 + 30 = 80。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.medium, "pl-math-m-06", "6 \u{00d7} 9 = ?", ["45", "54", "63", "72"], 1, "乘法口诀六九五十四。", "6 \u{00d7} 9 = 54。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.hard, "pl-math-h-04", "一个盒子里有 24 支笔，平均分给 4 个小朋友，每人几支？", ["4", "5", "6", "8"], 2, "平均分用除法。", "24 \u{00f7} 4 = 6 支。")
        add(&items, GradeBands.primaryLower, Subjects.math, Difficulties.hard, "pl-math-h-05", "小红有 3 本故事书，小花的故事书是小红的两倍，两人一共有几本？", ["6", "9", "12", "15"], 1, "先算小花的。", "小花有 3\u{00d7}2=6 本，共有 3+6=9 本。")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.easy, "pl-en-e-06", "What color is a banana?", ["Red", "Blue", "Yellow", "Green"], 2, "香蕉成熟时的颜色。", "A banana is yellow.")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.medium, "pl-en-m-05", "What does \(LQ)mother\(RQ) mean?", ["爸爸", "妈妈", "姐姐", "妹妹"], 1, "家里最辛苦的人之一。", "mother 是妈妈。")
        add(&items, GradeBands.primaryLower, Subjects.english, Difficulties.hard, "pl-en-h-05", "Choose: I ____ to school yesterday.", ["go", "goes", "went", "going"], 2, "yesterday 表示过去。", "过去时用 went。")

        // ===== Primary Upper (48) =====
        // Chinese
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.easy, "pu-cn-e-01", "\(LQ)专心致志\(RQ)中\(LQ)致\(RQ)的意思更接近哪一个？", ["送给", "达到", "文字", "招呼"], 1, "和集中有关。", "这里的\(LQ)致\(RQ)表示达到、集中。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.easy, "pu-cn-e-02", "\(LQ)画蛇添足\(RQ)是什么意思？", ["画得很好", "做了多余的事", "画得很慢", "画得很小"], 1, "蛇本来没有脚。", "画蛇添足比喻做了多余的事。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.easy, "pu-cn-e-03", "《西游记》中孙悟空的武器是什么？", ["金箍棒", "方天画戟", "青龙偃月刀", "丈八蛇矛"], 0, "也叫如意金箍棒。", "孙悟空用的是金箍棒。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.easy, "pu-cn-e-04", "\(LQ)亡羊补牢\(RQ)中的\(LQ)亡\(RQ)是什么意思？", ["死亡", "丢失", "逃亡", "灭亡"], 1, "羊圈破了。", "这里\(LQ)亡\(RQ)指丢失。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.easy, "pu-cn-e-05", "\(LQ)刻舟求剑\(RQ)讽刺了哪种人？", ["爱刻字的人", "不知变通的人", "爱收藏剑的人", "丢三落四的人"], 1, "在船上刻记号找剑。", "刻舟求剑讽刺不知事物已变化的人。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.medium, "pu-cn-m-01", "下面哪一句使用了比喻？", ["风轻轻吹过树梢。", "老师像园丁一样培育我们。", "他今天去了图书馆。", "教室里很安静。"], 1, "注意有没有\(LQ)像\(RQ)。", "\(LQ)老师像园丁一样培育我们\(RQ)使用了比喻。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.medium, "pu-cn-m-02", "\(LQ)守株待兔\(RQ)告诉我们什么道理？", ["要爱护动物", "不要存有侥幸心理", "要每天种树", "要多养兔子"], 1, "等着兔子撞树。", "守株待兔比喻存有侥幸心理，不劳而获。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.medium, "pu-cn-m-03", "下列句子中标点符号使用正确的是？", ["你去过北京吗？", "你去过北京吗。", "你去过北京吗！", "你去过北京吗，" ], 0, "疑问句用问号。", "疑问句末尾用问号。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.medium, "pu-cn-m-04", "\(LQ)掩耳盗铃\(RQ)中的人在做什么？", ["捂住自己的耳朵偷铃铛", "把铃铛藏起来", "把耳朵堵上不听铃声", "把铃铛卖掉"], 0, "以为自己听不到别人也听不到。", "掩耳盗铃是捂住自己的耳朵去偷铃铛。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.medium, "pu-cn-m-05", "下列哪个不是描写春天的成语？", ["春暖花开", "鸟语花香", "冰天雪地", "万物复苏"], 2, "哪个和寒冷有关？", "冰天雪地是冬天的景象。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.hard, "pu-cn-h-01", "\(LQ)欲穷千里目，更上一层楼\(RQ)表达的意思更接近哪项？", ["多睡觉", "多吃饭", "想看得更远要站得更高", "要去爬山"], 2, "和看得更远有关。", "它表达了想看得更远，需要站得更高。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.hard, "pu-cn-h-02", "下列哪句是描写西湖的诗句？", ["飞流直下三千尺", "欲把西湖比西子", "黄河远上白云间", "日照香炉生紫烟"], 1, "苏轼的诗。", "欲把西湖比西子，淡妆浓抹总相宜。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.hard, "pu-cn-h-03", "\(LQ)横看成岭侧成峰\(RQ)描写的是哪座山？", ["泰山", "华山", "庐山", "黄山"], 2, "苏轼《题西林壁》。", "这首诗写的是庐山。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.hard, "pu-cn-h-04", "下列词语的构词方式和其他三个不同的是？", ["动静", "开关", "明亮", "大小"], 2, "哪一组不是反义组合？", "\(LQ)明亮\(RQ)不是反义词组合。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.hard, "pu-cn-h-05", "\(LQ)不教胡马度阴山\(RQ)中\(LQ)教\(RQ)的读音是？", ["ji\u{0101}o", "ji\u{00e0}o", "xi\u{00e1}o", "xu\u{00e9}"], 0, "通假字，同\(LQ)叫\(RQ)读。", "这里读 ji\u{0101}o，意为令、让。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.hard, "pu-cn-h-06", "下列哪个句子是陈述句？", ["我们去上学。", "你去上学吗？", "快去上学！", "谁去上学？"], 0, "陈述一件事实的句子。", "\(LQ)我们去上学\(RQ)是陈述句。")

        // Math
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.easy, "pu-math-e-01", "0.5 + 0.25 = ?", ["0.65", "0.70", "0.75", "0.80"], 2, "小数点对齐。", "0.5 + 0.25 = 0.75。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.easy, "pu-math-e-02", "1/4 + 1/4 = ?", ["1/2", "1/4", "2/8", "1/8"], 0, "分母相同，分子相加。", "1/4 + 1/4 = 2/4 = 1/2。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.easy, "pu-math-e-03", "3 的 4 倍是多少？", ["7", "10", "12", "15"], 2, "3 \u{00d7} 4 = ?", "3 \u{00d7} 4 = 12。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.easy, "pu-math-e-04", "3.2 - 1.1 = ?", ["2.1", "2.2", "1.1", "4.3"], 0, "小数减法对齐。", "3.2 - 1.1 = 2.1。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.easy, "pu-math-e-05", "25 + 37 = ?", ["52", "62", "72", "82"], 1, "个位十位分别加。", "25 + 37 = 62。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.medium, "pu-math-m-01", "一个长方形长 8 厘米，宽 5 厘米，面积是多少？", ["13 平方厘米", "26 平方厘米", "40 平方厘米", "80 平方厘米"], 2, "面积 = 长 \u{00d7} 宽。", "8 \u{00d7} 5 = 40。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.medium, "pu-math-m-02", "720 秒等于多少分钟？", ["7 分钟", "12 分钟", "60 分钟", "120 分钟"], 1, "60 秒 = 1 分钟。", "720 \u{00f7} 60 = 12 分钟。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.medium, "pu-math-m-03", "一个三角形的三个角分别是 60\u{00b0}、80\u{00b0}、？", ["30\u{00b0}", "40\u{00b0}", "60\u{00b0}", "80\u{00b0}"], 1, "三角形内角和 180\u{00b0}。", "180 - 60 - 80 = 40\u{00b0}。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.medium, "pu-math-m-04", "1 千克等于多少克？", ["10", "100", "1000", "10000"], 2, "千进制。", "1 千克 = 1000 克。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.medium, "pu-math-m-05", "36 \u{00f7} 6 \u{00d7} 2 = ?", ["3", "6", "12", "18"], 2, "从左到右依次计算。", "36 \u{00f7} 6 = 6，6 \u{00d7} 2 = 12。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.hard, "pu-math-h-01", "一根绳子长 12 米，用去它的 1/3，还剩多少米？", ["4 米", "6 米", "8 米", "9 米"], 2, "先算用去了多少。", "12 \u{00d7} 1/3 = 4，用后还剩 8 米。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.hard, "pu-math-h-02", "小华跑 100 米用了 15 秒，平均每秒跑多少米？", ["5.5", "6.0", "6.7", "7.5"], 2, "速度 = 路程 \u{00f7} 时间。", "100 \u{00f7} 15 \u{2248} 6.7。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.hard, "pu-math-h-03", "一个正方形周长 24 厘米，面积是多少？", ["24 平方厘米", "36 平方厘米", "48 平方厘米", "64 平方厘米"], 1, "先求边长再求面积。", "边长 24 \u{00f7} 4 = 6，面积 6 \u{00d7} 6 = 36。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.hard, "pu-math-h-04", "小明 8 岁，爸爸 36 岁，爸爸比小明大几岁？几年后爸爸的年龄是小明的 3 倍？", ["大 28 岁，6 年后", "大 28 岁，4 年后", "大 28 岁，5 年后", "大 28 岁，3 年后"], 0, "列方程解。", "大 28 岁。设 x 年后，(8 + x) \u{00d7} 3 = 36 + x，解得 x = 6。")

        // English
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.easy, "pu-en-e-01", "In \(LQ)I go to school by bus\(RQ), what does \(LQ)by bus\(RQ) mean?", ["在公交车上", "乘公交车", "去公交站", "修公交车"], 1, "表示交通方式。", "by bus 表示乘公交车。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.easy, "pu-en-e-02", "What day is \(LQ)Monday\(RQ)?", ["星期二", "星期三", "星期一", "星期日"], 2, "一周的开始。", "Monday 是星期一。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.easy, "pu-en-e-03", "下面哪个是冬天的英文？", ["spring", "summer", "autumn", "winter"], 3, "会下雪的季节。", "winter 是冬天。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.easy, "pu-en-e-04", "What is the third month of the year?", ["January", "February", "March", "April"], 2, "三月。", "March 是三月份。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.easy, "pu-en-e-05", "\(LQ)Excuse me\(RQ) means?", ["对不起", "请问/打扰一下", "没关系", "你好"], 1, "礼貌地引起注意。", "Excuse me 是打扰一下/请问。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.medium, "pu-en-m-01", "Which sentence is correct?", ["She have a cat.", "She has a cat.", "She haves a cat.", "She having a cat."], 1, "第三人称单数。", "主语是 She，动词应使用 has。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.medium, "pu-en-m-02", "What is the opposite of \(LQ)big\(RQ)?", ["small", "tall", "fast", "long"], 0, "反义词。", "big 的反义词是 small。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.medium, "pu-en-m-03", "选择正确的介词：I go to school ____ foot.", ["by", "on", "in", "at"], 1, "固定搭配。", "on foot 步行。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.medium, "pu-en-m-04", "Which word means \(LQ)医生\(RQ)?", ["teacher", "doctor", "driver", "farmer"], 1, "在医院工作的。", "doctor 是医生。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.medium, "pu-en-m-05", "What is the past tense of \(LQ)go\(RQ)?", ["goed", "went", "gone", "going"], 1, "不规则动词变化。", "go 的过去式是 went。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.hard, "pu-en-h-01", "Choose: There ____ two books on the desk.", ["is", "am", "are", "be"], 2, "主语是复数。", "two books 是复数，因此用 are。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.hard, "pu-en-h-02", "Complete: I ____ a teacher 5 years ago.", ["am", "was", "were", "be"], 1, "5 years ago 是过去时。", "I 用 was。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.hard, "pu-en-h-03", "Choose: She ____ to school every day.", ["go", "goes", "going", "went"], 1, "第三人称单数一般现在时。", "She goes to school every day。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.hard, "pu-en-h-04", "Which sentence is correct?", ["He doesn't likes coffee.", "He don't like coffee.", "He doesn't like coffee.", "He not like coffee."], 2, "第三人称否定用 doesn't + 原形。", "He doesn't like coffee.")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.hard, "pu-en-h-05", "What does \(LQ)She is reading a book\(RQ) mean?", ["她买了一本书", "她正在读一本书", "她写了一本书", "她借了一本书"], 1, "reading 是正在读。", "She is reading a book = 她正在读一本书。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.hard, "pu-en-h-06", "Which is a comparative adjective?", ["good", "better", "best", "well"], 1, "比较级形式。", "better 是比较级。")

        // Primary Upper extra questions
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.easy, "pu-cn-e-06", "\(LQ)叶\(RQ)字的部首是什么？", ["口字旁", "十字旁", "口字旁", "口"], 0, "左边是口。", "\(LQ)叶\(RQ)的部首是口字旁。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.medium, "pu-cn-m-06", "\(LQ)望梅止渴\(RQ)中主人公是谁？", ["诸葛亮", "曹操", "刘备", "关羽"], 1, "三国中的人物。", "望梅止渴说的是曹操的故事。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.hard, "pu-cn-h-07", "\(LQ)遥知不是雪，为有暗香来\(RQ)描写的是什么花？", ["桃花", "杏花", "梅花", "荷花"], 2, "王安石的诗。", "出自王安石的《梅花》。")
        add(&items, GradeBands.primaryUpper, Subjects.chinese, Difficulties.hard, "pu-cn-h-08", "下列句子中，属于反问句的是？", ["今天星期几？", "难道你不知道吗？", "请坐。", "今天天气真好。"], 1, "用反问语气表达肯定。", "\(LQ)难道你不知道吗？\(RQ)是反问句。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.easy, "pu-math-e-06", "5.5 - 3.2 = ?", ["1.3", "2.3", "3.3", "4.3"], 1, "小数减法。", "5.5 - 3.2 = 2.3。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.medium, "pu-math-m-06", "2 \u{00d7} 15 = ?", ["25", "28", "30", "35"], 2, "2 乘以 15。", "2 \u{00d7} 15 = 30。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.hard, "pu-math-h-05", "一个长方形的长是 10 厘米，宽比长少 3 厘米，面积是多少？", ["30 平方厘米", "50 平方厘米", "70 平方厘米", "100 平方厘米"], 2, "先求宽再求面积。", "宽 = 7，面积 = 10 \u{00d7} 7 = 70。")
        add(&items, GradeBands.primaryUpper, Subjects.math, Difficulties.hard, "pu-math-h-06", "玩具车原价 80 元，打八折后是多少元？", ["56 元", "60 元", "64 元", "72 元"], 2, "八折 = 80% \u{00d7} 原价。", "80 \u{00d7} 0.8 = 64 元。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.easy, "pu-en-e-06", "What does \(LQ)fruit\(RQ) mean?", ["蔬菜", "水果", "面包", "牛奶"], 1, "苹果、香蕉都是。", "fruit 是水果。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.medium, "pu-en-m-06", "Choose: I have ____ orange.", ["a", "an", "the", "some"], 1, "orange 以元音音素开头。", "用 an。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.hard, "pu-en-h-07", "Choose: They ____ playing football now.", ["is", "am", "are", "be"], 2, "主语是 They。", "They 复数用 are。")
        add(&items, GradeBands.primaryUpper, Subjects.english, Difficulties.hard, "pu-en-h-08", "What is the past tense of \(LQ)eat\(RQ)?", ["eated", "ate", "aten", "eating"], 1, "不规则动词。", "eat 的过去式是 ate。")

        // ===== Junior High (56) =====
        // Chinese
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.easy, "jh-cn-e-01", "\(LQ)温故知新\(RQ)中\(LQ)故\(RQ)的意思是什么？", ["旧的", "故事", "故乡", "故意"], 0, "和\(LQ)新\(RQ)相对。", "\(LQ)故\(RQ)在这里指旧的、学过的。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.easy, "jh-cn-e-02", "被鲁迅称为史家之绝唱，无韵之离骚的作品是？", ["《汉书》", "《史记》", "《资治通鉴》", "《战国策》"], 1, "司马迁的作品。", "鲁迅高度评价《史记》。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.easy, "jh-cn-e-03", "\(LQ)但愿人长久，千里共婵娟\(RQ)的作者是？", ["李白", "杜甫", "苏轼", "白居易"], 2, "《水调歌头》。", "这句词出自苏轼的《水调歌头》。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.easy, "jh-cn-e-04", "\(LQ)三人行，必有我师焉\(RQ)出自哪部著作？", ["《孟子》", "《论语》", "《大学》", "《中庸》"], 1, "孔子的话。", "出自《论语\u{00b7}述而》。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.easy, "jh-cn-e-05", "\(LQ)孔明\(RQ)是《三国演义》中谁的字？", ["曹操", "刘备", "孙权", "诸葛亮"], 3, "卧龙先生。", "孔明是诸葛亮的字。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.medium, "jh-cn-m-01", "下列词语中，没有错别字的是哪一项？", ["迫不急待", "一丝不苟", "再接再励", "谈笑风声"], 1, "看成语有没有常见误写。", "正确写法是一丝不苟。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.medium, "jh-cn-m-02", "\(LQ)世外桃源\(RQ)出自谁的作品？", ["陶渊明", "欧阳修", "范仲淹", "王维"], 0, "《桃花源记》。", "出自陶渊明的《桃花源记》。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.medium, "jh-cn-m-03", "下列修辞手法判断正确的是？", ["月亮像小船——拟人", "月亮像小船——比喻", "月亮像小船——排比", "月亮像小船——夸张"], 1, "有\(LQ)像\(RQ)是比喻的标志。", "\(LQ)月亮像小船\(RQ)使用了比喻。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.medium, "jh-cn-m-04", "\(LQ)醉翁之意不在酒\(RQ)的下一句是？", ["在乎山水之间也", "在乎酒量之大也", "在乎朋友之间也", "在乎天地之间也"], 0, "欧阳修的名句。", "在乎山水之间也。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.medium, "jh-cn-m-05", "下列哪个成语出自《史记》？", ["完璧归赵", "守株待兔", "亡羊补牢", "画蛇添足"], 0, "关于蔺相如的故事。", "完璧归赵出自《史记\u{00b7}廉颇蔺相如列传》。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.hard, "jh-cn-h-01", "下列句子中，没有语病的是哪一句？", ["通过努力，使他取得了进步。", "我们要防止类似事故不再发生。", "同学们认真完成了老师布置的作业。", "这本书大概大约有三百页。"], 2, "留意重复和成分残缺。", "\(LQ)同学们认真完成了老师布置的作业\(RQ)没有语病。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.hard, "jh-cn-h-02", "《岳阳楼记》中\(LQ)先天下之忧而忧\(RQ)的下一句是？", ["后天下之乐而乐", "不以物喜不以己悲", "处江湖之远则忧其君", "居庙堂之高则忧其民"], 0, "范仲淹的名句。", "后一句是\(LQ)后天下之乐而乐\(RQ)。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.hard, "jh-cn-h-03", "下列词语中注音全部正确的是？", ["参差(can cha)", "参差(cen ci)", "参差(can ci)", "参差(cen cha)"], 1, "注意准确读音。", "参差的正确读音是 cen ci。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.hard, "jh-cn-h-04", "\(LQ)山重水复疑无路，柳暗花明又一村\(RQ)出自？", ["陆游《游山西村》", "苏轼《题西林壁》", "李白《望庐山瀑布》", "杜甫《春夜喜雨》"], 0, "陆游的名句。", "出自陆游的《游山西村》。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.hard, "jh-cn-h-05", "下列句子中加点词解释错误的是哪一项？", ["及其日中如探汤(汤：热水)", "我以日始出时去人近(去：距离)", "但微颔之(颔：点头)", "思而不学则殆(殆：危险)"], 3, "注意通假用法。", "殆在这里指疑惑而不是危险。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.hard, "jh-cn-h-06", "\(LQ)安得广厦千万间，大庇天下寒士俱欢颜\(RQ)表达了什么情感？", ["对自然景色的赞叹", "对朋友离别的伤感", "对天下穷苦人的同情与关怀", "对官场生活的厌倦"], 2, "杜甫的诗。", "表达了杜甫对天下穷苦人的关怀。")

        // Math
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.easy, "jh-math-e-01", "解方程：x + 5 = 12，x = ?", ["5", "6", "7", "8"], 2, "两边同时减 5。", "x = 12 - 5 = 7。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.easy, "jh-math-e-02", "-5 + 3 = ?", ["-8", "-2", "2", "8"], 1, "负数加正数。", "-5 + 3 = -2。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.easy, "jh-math-e-03", "圆的周长公式是？", ["2\u{03c0}r", "\u{03c0}r\u{00b2}", "\u{03c0}d\u{00b2}", "2\u{03c0}r\u{00b2}"], 0, "\u{03c0}乘以直径。", "周长 = 2\u{03c0}r = \u{03c0}d。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.easy, "jh-math-e-04", "| -8 | = ?", ["-8", "0", "8", "16"], 2, "绝对值表示到原点的距离。", "| -8 | = 8。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.easy, "jh-math-e-05", "一个等腰三角形底角 70\u{00b0}，顶角是？", ["30\u{00b0}", "40\u{00b0}", "70\u{00b0}", "110\u{00b0}"], 1, "等腰三角形两底角相等。", "180 - 70 \u{00d7} 2 = 40\u{00b0}。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.medium, "jh-math-m-01", "解方程：2x + 3 = 11，x = ?", ["2", "3", "4", "5"], 2, "先移项，再除以系数。", "2x = 8，所以 x = 4。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.medium, "jh-math-m-02", "一个等腰三角形的底角是 70\u{00b0}，顶角是多少？", ["30\u{00b0}", "40\u{00b0}", "70\u{00b0}", "110\u{00b0}"], 1, "内角和 180\u{00b0}。", "180 - 70 \u{00d7} 2 = 40\u{00b0}。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.medium, "jh-math-m-03", "(-2)\u{00b2} = ?", ["-4", "-2", "2", "4"], 3, "负数的平方。", "(-2)\u{00b2} = 4。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.medium, "jh-math-m-04", "如果 a \u{00f7} b = 3，那么 (a \u{00d7} 2) \u{00f7} b = ?", ["3", "5", "6", "9"], 2, "被除数扩大 2 倍。", "a \u{00f7} b = 3，则 2a \u{00f7} b = 6。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.medium, "jh-math-m-05", "下列哪个数是无理数？", ["0.333...", "\u{03c0}", "1/2", "\u{221a}9"], 1, "无限不循环小数。", "\u{03c0} 是无理数。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.hard, "jh-math-h-01", "若 a:b = 2:3，且 a + b = 25，则 a = ?", ["10", "12", "15", "18"], 0, "先算总份数。", "总份数是 5 份，每份 5，所以 a = 10。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.hard, "jh-math-h-02", "分解因式：x\u{00b2} - 9 = ?", ["(x-3)\u{00b2}", "(x+3)(x-3)", "(x+9)(x-9)", "x(x-9)"], 1, "平方差公式。", "x\u{00b2} - 9 = (x+3)(x-3)。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.hard, "jh-math-h-03", "一次函数 y = 2x - 1 与 x 轴的交点坐标是？", ["(0, -1)", "(0.5, 0)", "(-0.5, 0)", "(0, 1)"], 1, "令 y = 0。", "2x - 1 = 0，x = 0.5。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.hard, "jh-math-h-04", "一个圆的半径是 5，面积是多少？", ["25\u{03c0}", "10\u{03c0}", "5\u{03c0}", "15\u{03c0}"], 0, "面积 = \u{03c0}r\u{00b2}。", "面积 = 25\u{03c0}。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.hard, "jh-math-h-05", "解方程组：x + y = 10, x - y = 4，x = ?", ["3", "5", "7", "8"], 2, "两式相加消去 y。", "2x = 14，x = 7。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.hard, "jh-math-h-06", "一个直角三角形的两条直角边分别是 3 和 4，斜边长是？", ["5", "6", "7", "8"], 0, "勾股定理。", "\u{221a}(3\u{00b2} + 4\u{00b2}) = \u{221a}25 = 5。")

        // English
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.easy, "jh-en-e-01", "What does \(LQ)library\(RQ) mean?", ["书店", "图书馆", "教室", "食堂"], 1, "可以借书的地方。", "library 是图书馆。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.easy, "jh-en-e-02", "Which word is a verb?", ["beautiful", "happiness", "run", "table"], 2, "表示动作的词。", "run 是动词。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.easy, "jh-en-e-03", "The negative form of \(LQ)He is tall\(RQ) is?", ["He is not tall.", "He not is tall.", "He is no tall.", "He does not tall."], 0, "系动词后加 not。", "否定句是 He is not tall。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.easy, "jh-en-e-04", "What does \(LQ)beautiful\(RQ) mean?", ["丑陋的", "美丽的", "高大的", "聪明的"], 1, "形容很漂亮。", "beautiful 意思是美丽的。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.easy, "jh-en-e-05", "Which is a season?", ["Monday", "January", "Summer", "Morning"], 2, "一年中的四个季节之一。", "Summer 是夏季。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.medium, "jh-en-m-01", "If it ____ tomorrow, we will stay at home.", ["rain", "rains", "rained", "will rain"], 1, "if 条件句常用一般现在时表将来。", "主句用 will stay，从句用 rains。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.medium, "jh-en-m-02", "She ____ to school every day.", ["go", "goes", "going", "went"], 1, "第三人称单数一般现在时。", "She goes to school every day。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.medium, "jh-en-m-03", "Which is correct?", ["He can swims.", "He can swimming.", "He can swim.", "He can swam."], 2, "情态动词后接动词原形。", "can 后面用动词原形 swim。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.medium, "jh-en-m-04", "Choose: I ____ a student.", ["am", "is", "are", "be"], 0, "系动词与主语搭配。", "I 后面用 am。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.medium, "jh-en-m-05", "What does \(LQ)usually\(RQ) mean?", ["从不", "经常", "通常", "偶尔"], 2, "频率副词表示大多数时候。", "usually 意思是通常。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.hard, "jh-en-h-01", "Choose: He is good at ____ basketball.", ["play", "to play", "playing", "played"], 2, "be good at 后接动名词。", "be good at 后面接 playing。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.hard, "jh-en-h-02", "I have been to Beijing ____ three times.", ["for", "since", "in", "/"], 3, "通常不加介词。", "three times 前通常不加介词。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.hard, "jh-en-h-03", "The movie ____ already ____ when I arrived.", ["has; started", "had; started", "was; starting", "is; started"], 1, "过去的过去用过去完成时。", "arrived 是过去，在此之前已经开始了。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.hard, "jh-en-h-04", "She asked me ____ I could help her.", ["that", "if", "what", "which"], 1, "宾语从句连接词。", "ask if/whether 表示是否。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.hard, "jh-en-h-05", "Choose: The man ____ is standing there is my uncle.", ["who", "which", "what", "whom"], 0, "先行词是人，作主语用 who。", "who 引导定语从句修饰 the man。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.hard, "jh-en-h-06", "\(LQ)Not only he but also I ____ interested in music\(RQ). Fill in:", ["am", "is", "are", "be"], 0, "就近原则。", "谓语动词与 I 保持一致，用 am。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.hard, "jh-en-h-07", "Choose: I ____ him since 2018.", ["know", "knew", "have known", "had known"], 2, "since 2018 用现在完成时。", "I have known him since 2018。")

        // Junior High extra questions
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.easy, "jh-cn-e-06", "\(LQ)水落石出\(RQ)中\(LQ)落\(RQ)的意思是？", ["下降", "掉落", "落后", "落下"], 0, "水位下降。", "\(LQ)落\(RQ)在这里指下降。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.medium, "jh-cn-m-06", "下列哪部作品是鲁迅的散文集？", ["《呐喊》", "《彷徨》", "《朝花夕拾》", "《野草》"], 2, "回忆性散文。", "《朝花夕拾》是鲁迅的散文集。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.hard, "jh-cn-h-07", "\(LQ)长风破浪会有时，直挂云帆济沧海\(RQ)的作者是？", ["杜甫", "李白", "王维", "白居易"], 1, "诗仙李白。", "出自李白的《行路难》。")
        add(&items, GradeBands.juniorHigh, Subjects.chinese, Difficulties.hard, "jh-cn-h-08", "下列句子中，加点词用法与其他三项不同的是？", ["从小丘西行百二十步", "斗折蛇行", "其一犬坐于前", "学而时习之"], 3, "哪一项不是名词作状语？", "\(LQ)学而时习之\(RQ)中的\(LQ)时\(RQ)是名词作状语。其他也都是名词作状语。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.easy, "jh-math-e-06", "下列哪个是方程 2x = 10 的解？", ["3", "4", "5", "6"], 2, "两边除以 2。", "x = 5。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.medium, "jh-math-m-06", "(-3) \u{00d7} (-4) = ?", ["-12", "-7", "7", "12"], 3, "负数乘以负数得正数。", "(-3) \u{00d7} (-4) = 12。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.hard, "jh-math-h-07", "一个圆柱的底面半径是 3，高是 5，体积是多少？", ["30\u{03c0}", "45\u{03c0}", "60\u{03c0}", "75\u{03c0}"], 1, "体积 V = \u{03c0}r\u{00b2}h。", "\u{03c0} \u{00d7} 9 \u{00d7} 5 = 45\u{03c0}。")
        add(&items, GradeBands.juniorHigh, Subjects.math, Difficulties.hard, "jh-math-h-08", "一个袋子里有 3 个红球和 2 个蓝球，随机摸一个摸到红球的概率是？", ["1/5", "2/5", "3/5", "4/5"], 2, "红球数除以总数。", "3/(3+2) = 3/5。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.easy, "jh-en-e-06", "What is the antonym of \(LQ)early\(RQ)?", ["soon", "late", "fast", "soon"], 1, "反义词。", "early 的反义词是 late。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.medium, "jh-en-m-06", "Choose: He ____ play the guitar when he was five.", ["can", "could", "may", "must"], 1, "when he was five 是过去。", "could 是 can 的过去式。")
        add(&items, GradeBands.juniorHigh, Subjects.english, Difficulties.hard, "jh-en-h-08", "Choose: This is the most interesting book ____ I have ever read.", ["which", "that", "what", "who"], 1, "最高级后用 that。", "先行词被最高级修饰时用 that。")

        // ===== Senior High (56) =====
        // Chinese
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.easy, "sh-cn-e-01", "\(LQ)锲而不舍，金石可镂\(RQ)出自哪部作品？", ["《论语》", "《荀子》", "《孟子》", "《庄子》"], 1, "荀子的名篇。", "出自《荀子\u{00b7}劝学》。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.easy, "sh-cn-e-02", "《红楼梦》的作者是？", ["曹雪芹", "施耐庵", "罗贯中", "吴承恩"], 0, "清代小说家。", "《红楼梦》的作者是曹雪芹。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.easy, "sh-cn-e-03", "\(LQ)落霞与孤鹜齐飞，秋水共长天一色\(RQ)出自？", ["《滕王阁序》", "《岳阳楼记》", "《醉翁亭记》", "《赤壁赋》"], 0, "王勃的名篇。", "出自王勃的《滕王阁序》。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.easy, "sh-cn-e-04", "《水浒传》的作者是？", ["曹雪芹", "施耐庵", "罗贯中", "吴承恩"], 1, "明代小说。", "《水浒传》的作者是施耐庵。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.easy, "sh-cn-e-05", "\(LQ)己所不欲，勿施于人\(RQ)出自？", ["《孟子》", "《论语》", "《大学》", "《中庸》"], 1, "孔子的名言。", "出自《论语\u{00b7}卫灵公》。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.medium, "sh-cn-m-01", "下列成语使用恰当的是哪一项？", ["这座城市交通发达，四通八达。", "他做事总是马马虎虎，却被大家赞为精益求精。", "听到这个消息，他高兴得忍俊不禁地哭了。", "课堂上大家沉默不语，场面热火朝天。"], 0, "看词义和语境是否一致。", "\(LQ)四通八达\(RQ)用于形容交通便利，使用恰当。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.medium, "sh-cn-m-02", "\(LQ)大江东去，浪淘尽，千古风流人物\(RQ)的词牌名是？", ["菩萨蛮", "念奴娇", "蝶恋花", "浣溪沙"], 1, "苏轼的名篇。", "这是《念奴娇\u{00b7}赤壁怀古》。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.medium, "sh-cn-m-03", "\(LQ)以子之矛，陷子之盾\(RQ)揭示的是什么逻辑错误？", ["偷换概念", "自相矛盾", "以偏概全", "循环论证"], 1, "《韩非子》中的故事。", "这是自相矛盾的典故。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.medium, "sh-cn-m-04", "\(LQ)无边落木萧萧下，不尽长江滚滚来\(RQ)的作者是？", ["李白", "杜甫", "王维", "白居易"], 1, "被称为诗圣。", "出自杜甫的《登高》。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.medium, "sh-cn-m-05", "下列各句中，加点的成语使用恰当的一句是？", ["他在演讲时夸夸其谈，赢得了阵阵掌声。", "故宫的建筑富丽堂皇，令人叹为观止。", "他总是不以为然别人的建议。", "听到这个消息，他显得漫不经心，十分在意。"], 1, "哪个成语的含义和语境是一致的？", "叹为观止的意思是赞美看到的事物好到了极点。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.hard, "sh-cn-h-01", "\(LQ)不以物喜，不以己悲\(RQ)体现的核心态度更接近哪项？", ["随遇而安", "宠辱不惊", "锋芒毕露", "盲目乐观"], 1, "强调内心稳定。", "这句话体现的是宠辱不惊、保持平和。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.hard, "sh-cn-h-02", "下列文言句式中，属于宾语前置的是？", ["蚓无爪牙之利", "何以战", "青，取之于蓝", "师者，所以传道受业解惑也"], 1, "疑问代词作宾语前置。", "\(LQ)何以战\(RQ)即\(LQ)以何战\(RQ)，宾语前置。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.hard, "sh-cn-h-03", "《红楼梦》中\(LQ)机关算尽太聪明，反误了卿卿性命\(RQ)说的是？", ["林黛玉", "薛宝钗", "王熙凤", "贾探春"], 2, "最精明能干的那位。", "这句说的是王熙凤。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.hard, "sh-cn-h-04", "下列哪个不是骈文的特点？", ["对仗工整", "多用典故", "押韵严格", "辞藻华丽"], 2, "骈文不一定押韵。", "骈文讲究对仗，但不严格要求押韵。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.hard, "sh-cn-h-05", "下列句子中，与例句句式相同的是？例句：甚矣，汝之不惠", ["贤哉，回也", "何以解忧", "不拘于时", "马之千里者"], 0, "主谓倒装句。", "\(LQ)贤哉，回也\(RQ)也是主谓倒装。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.hard, "sh-cn-h-06", "\(LQ)一骑红尘妃子笑\(RQ)中的\(LQ)妃子\(RQ)指的是？", ["武则天", "杨玉环", "王昭君", "西施"], 1, "杜牧的诗。", "指的是杨贵妃杨玉环。")

        // Math
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.easy, "sh-math-e-01", "已知一次函数 y = 2x + 1，当 x = 3 时，y = ?", ["5", "6", "7", "8"], 2, "把 x = 3 代入。", "2 \u{00d7} 3 + 1 = 7。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.easy, "sh-math-e-02", "log\u{2082}8 = ?", ["2", "3", "4", "8"], 1, "2 的几次方等于 8？", "2\u{00b3} = 8，所以 log\u{2082}8 = 3。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.easy, "sh-math-e-03", "圆心在原点，半径为 2 的圆方程是？", ["x\u{00b2} + y\u{00b2} = 4", "x\u{00b2} + y\u{00b2} = 2", "x + y = 2", "x\u{00b2} - y\u{00b2} = 4"], 0, "x\u{00b2} + y\u{00b2} = r\u{00b2}。", "x\u{00b2} + y\u{00b2} = 4。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.easy, "sh-math-e-04", "i\u{00b2} = ?（其中 i 是虚数单位）", ["1", "-1", "i", "-i"], 1, "虚数的基本性质。", "i\u{00b2} = -1。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.easy, "sh-math-e-05", "等差数列 5, 8, 11, 14, ... 的公差是？", ["2", "3", "4", "5"], 1, "相邻两项的差。", "后项减前项得公差 3。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.medium, "sh-math-m-01", "函数 y = x\u{00b2} - 4x + 3 的顶点横坐标是？", ["1", "2", "3", "4"], 1, "顶点横坐标公式是 -b / 2a。", "a = 1, b = -4，所以横坐标是 2。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.medium, "sh-math-m-02", "数列 1, 4, 7, 10, ... 的第 10 项是？", ["28", "29", "30", "31"], 0, "等差数列，公差 3。", "a\u{2081}\u{2080} = 1 + 3 \u{00d7} 9 = 28。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.medium, "sh-math-m-03", "sin 30\u{00b0} = ?", ["0", "1/2", "\u{221a}2/2", "1"], 1, "特殊角的三角函数值。", "sin 30\u{00b0} = 1/2。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.medium, "sh-math-m-04", "lim(x\u{2192}0) sin x / x = ?", ["0", "1", "\u{221e}", "不存在"], 1, "重要极限。", "lim(x\u{2192}0) sin x / x = 1。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.medium, "sh-math-m-05", "已知 f(x) = 3x - 2，则 f\u{207b}\u{00b9}(7) = ?", ["2", "3", "4", "5"], 1, "解方程。", "3x - 2 = 7，x = 3。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.hard, "sh-math-h-01", "已知 f(x) = 2x - 1，则 f\u{207b}\u{00b9}(3) = ?", ["1", "2", "3", "5"], 1, "反函数就是把 y 代回去。", "2x - 1 = 3，x = 2。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.hard, "sh-math-h-02", "椭圆 x\u{00b2}/9 + y\u{00b2}/4 = 1 的长轴长是？", ["2", "3", "4", "6"], 3, "长轴在 x 方向。", "a\u{00b2} = 9，a = 3，长轴长 2a = 6。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.hard, "sh-math-h-03", "lim(x\u{2192}0) sin x / x = ?", ["0", "1", "\u{221e}", "不存在"], 1, "重要极限。", "lim(x\u{2192}0) sin x / x = 1。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.hard, "sh-math-h-04", "向量 a=(1,2)，b=(3,4)，a\u{00b7}b = ?", ["5", "7", "11", "14"], 2, "点乘：横乘横+纵乘纵。", "1\u{00d7}3 + 2\u{00d7}4 = 11。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.hard, "sh-math-h-05", "函数 f(x) = x\u{00b3} - 3x 的导数是？", ["x\u{00b2} - 3", "3x\u{00b2} - 3", "3x\u{00b2} - 3x", "x\u{00b2} - 3x"], 1, "幂函数求导公式。", "f\u{2032}(x) = 3x\u{00b2} - 3。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.hard, "sh-math-h-06", "从 5 个不同元素中选 2 个的组合数 C(5,2) = ?", ["5", "8", "10", "20"], 2, "组合公式。", "C(5,2) = 5! / (2! \u{00d7} 3!) = 10。")

        // English
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.easy, "sh-en-e-01", "What is the meaning of \(LQ)significant\(RQ)?", ["小的", "重要的", "有趣的", "简单的"], 1, "同义词是 important。", "significant 意为重要的。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.easy, "sh-en-e-02", "Which is a countable noun?", ["water", "information", "book", "advice"], 2, "可数名词。", "book 是可数名词。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.easy, "sh-en-e-03", "The opposite of \(LQ)increase\(RQ) is?", ["decrease", "develop", "improve", "expand"], 0, "前缀 de- 表示相反。", "increase 的反义词是 decrease。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.easy, "sh-en-e-04", "What does \(LQ)therefore\(RQ) mean?", ["然而", "因此", "因为", "虽然"], 1, "表示因果关系的连接词。", "therefore 意为因此。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.easy, "sh-en-e-05", "Which word has the stress on the second syllable?", ["table", "begin", "apple", "happy"], 1, "哪个单词的重音在后面？", "begin 的重音在第二个音节。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.medium, "sh-en-m-01", "Choose: The book, together with the pens, ____ on the desk.", ["are", "were", "is", "be"], 2, "真正主语是 The book。", "真正主语是 The book，所以用 is。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.medium, "sh-en-m-02", "I wish I ____ fly to the moon.", ["can", "could", "will", "may"], 1, "wish 后接虚拟语气。", "与现在事实相反用 could。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.medium, "sh-en-m-03", "The building ____ stands at the corner is a library.", ["who", "which", "what", "where"], 1, "定语从句连接词。", "先行词是 building，用 which。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.medium, "sh-en-m-04", "He has been studying English ____ 2018.", ["for", "since", "in", "from"], 1, "时间点用 since。", "2018 是一个具体时间点。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.medium, "sh-en-m-05", "Choose: It is necessary that he ____ there on time.", ["is", "be", "was", "will be"], 1, "necessary that 后用虚拟语气。", "It is necessary that he be...。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.hard, "sh-en-h-01", "Choose: He insisted ____ paying for the meal.", ["on", "at", "for", "to"], 0, "固定搭配。", "固定搭配是 insist on doing sth。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.hard, "sh-en-h-02", "____ hard, you will succeed.", ["If you work", "If you will work", "Unless you work", "If you worked"], 0, "条件句。", "If 从句用一般现在时表将来。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.hard, "sh-en-h-03", "Not until the 1980s ____ in China.", ["did baseball become popular", "baseball became popular", "became baseball popular", "popular did baseball become"], 0, "Not until 提前，主句倒装。", "倒装结构：助动词 + 主语 + 动词。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.hard, "sh-en-h-04", "The professor suggested that the student ____ more reading.", ["do", "does", "did", "doing"], 0, "suggest 接虚拟语气。", "suggest that sb. (should) do。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.hard, "sh-en-h-05", "Choose: By next year, I ____ here for 10 years.", ["will work", "will have worked", "have worked", "had worked"], 1, "by next year 表示将来某时之前。", "用将来完成时 will have worked。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.hard, "sh-en-h-06", "\(LQ)Had it not been for your help, I would have failed\(RQ) is an example of:", ["inversion with conditional", "passive voice", "relative clause", "comparative structure"], 0, "虚拟条件句的倒装形式。", "这是 if 虚拟条件句的倒装。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.hard, "sh-en-h-07", "Choose: She is ____ her sister.", ["taller then", "taller than", "more tall than", "tall than"], 1, "比较级的正确结构。", "taller than 是比较级的正确形式。")

        // Senior High extra questions
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.easy, "sh-cn-e-06", "\(LQ)学而不思则罔，思而不学则殆\(RQ)出自？", ["《孟子》", "《论语》", "《道德经》", "《庄子》"], 1, "孔子的话。", "出自《论语\u{00b7}为政》。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.medium, "sh-cn-m-06", "\(LQ)莫道桑榆晚，为霞尚满天\(RQ)的作者是？", ["李白", "杜甫", "刘禹锡", "白居易"], 2, "唐代诗人。", "出自刘禹锡的《酬乐天咏老见示》。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.hard, "sh-cn-h-07", "\(LQ)舞幽壑之潜蛟，泣孤舟之嫠妇\(RQ)出自哪篇作品？", ["《赤壁赋》", "《滕王阁序》", "《岳阳楼记》", "《阿房宫赋》"], 0, "苏轼的作品。", "出自苏轼的《赤壁赋》。")
        add(&items, GradeBands.seniorHigh, Subjects.chinese, Difficulties.hard, "sh-cn-h-08", "下列哪个是《诗经》中的表现手法而不是内容分类？", ["风", "雅", "颂", "赋"], 3, "表现手法是赋比兴。", "赋比兴是《诗经》的三种表现手法。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.easy, "sh-math-e-06", "已知集合 A={1,2,3}，B={2,3,4}，A\u{222a}B = ?", ["{1,2,3,4}", "{2,3}", "{1,2,3,3,4}", "{1,4}"], 0, "并集是全部元素。", "A\u{222a}B = {1,2,3,4}。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.medium, "sh-math-m-06", "cos 0\u{00b0} = ?", ["0", "1/2", "\u{221a}2/2", "1"], 3, "特殊角的三角函数值。", "cos 0\u{00b0} = 1。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.hard, "sh-math-h-07", "双曲线 x\u{00b2}/4 - y\u{00b2}/9 = 1 的渐近线方程是？", ["y = \u{00b1}3/2 x", "y = \u{00b1}2/3 x", "y = \u{00b1}9/4 x", "y = \u{00b1}4/9 x"], 0, "渐近线公式。", "y = \u{00b1}(b/a)x = \u{00b1}3/2 x。")
        add(&items, GradeBands.seniorHigh, Subjects.math, Difficulties.hard, "sh-math-h-08", "已知等差数列 a\u{2081}=2，d=4，则 a\u{2086}=？", ["18", "20", "22", "24"], 2, "等差通项公式。", "a\u{2086} = 2 + 4 \u{00d7} 5 = 22。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.easy, "sh-en-e-06", "What does \(LQ)environment\(RQ) mean?", ["环境", "设备", "娱乐", "教育"], 0, "自然相关。", "environment 是环境。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.medium, "sh-en-m-06", "Choose: He is looking forward to ____ you.", ["meet", "meeting", "met", "meets"], 1, "look forward to 后接动名词。", "to 是介词，后面用动名词 meeting。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.hard, "sh-en-h-08", "The manager had his secretary ____ the report.", ["type", "to type", "typed", "typing"], 0, "have sb. do sth.。", "have sb. do sth. 表示让某人做某事。")
        add(&items, GradeBands.seniorHigh, Subjects.english, Difficulties.hard, "sh-en-h-09", "Choose: ____ you succeed!", ["May", "Must", "Should", "Will"], 0, "表示祝愿。", "May you succeed! 是一种祝愿的句型。")

        return items
    }

    private static func loadImportedQuestions() -> [QuestionItem] {
        guard let url = importedQuestionResourceURL(),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([QuestionItem].self, from: data) else {
            return []
        }

        var seenIDs = Set<String>()
        return decoded.filter { question in
            guard !question.id.isEmpty,
                  !question.prompt.isEmpty,
                  question.options.count >= 2,
                  question.answerIndex >= 0,
                  question.answerIndex < question.options.count,
                  question.gradeBand == GradeBands.primaryLower || question.gradeBand == GradeBands.primaryUpper,
                  Subjects.all.contains(question.subject),
                  Difficulties.all.contains(question.difficulty),
                  seenIDs.insert(question.id).inserted else {
                return false
            }
            return true
        }
    }

    private static func importedQuestionResourceURL() -> URL? {
        let fileName = "congcong_questions.json"
        var candidates: [URL] = []

        if let url = Bundle.main.url(forResource: "congcong_questions", withExtension: "json", subdirectory: "Resources") {
            candidates.append(url)
        }
        if let url = Bundle.main.url(forResource: "congcong_questions", withExtension: "json") {
            candidates.append(url)
        }
        if let resourceURL = Bundle.main.resourceURL {
            candidates.append(resourceURL.appendingPathComponent("Resources/\(fileName)"))
            candidates.append(resourceURL.appendingPathComponent(fileName))
        }

        let executableURL = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
        candidates.append(executableURL.appendingPathComponent("Resources/\(fileName)"))
        candidates.append(executableURL.appendingPathComponent(fileName))

        let sourceDirectory = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        candidates.append(sourceDirectory.appendingPathComponent("Resources/\(fileName)"))
        candidates.append(URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("Resources/\(fileName)"))

        return candidates.first { FileManager.default.fileExists(atPath: $0.path) }
    }

    private static func add(_ items: inout [QuestionItem], _ gradeBand: String, _ subject: String, _ difficulty: String, _ id: String, _ prompt: String, _ options: [String], _ answerIndex: Int, _ hint: String, _ explanation: String) {
        items.append(
            QuestionItem(
                id: id,
                gradeBand: gradeBand,
                subject: subject,
                difficulty: difficulty,
                prompt: prompt,
                options: options,
                answerIndex: answerIndex,
                hint: hint,
                explanation: explanation,
                reviewStatus: "approved"
            )
        )
    }
}
