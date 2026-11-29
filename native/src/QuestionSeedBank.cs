using System.Collections.Generic;

namespace StudentScreenManagerNative
{
    public static class QuestionSeedBank
    {
        public static List<QuestionItem> CreateSeeds()
        {
            List<QuestionItem> items = new List<QuestionItem>();

            Add(items, GradeBands.Kindergarten, Subjects.Chinese, Difficulties.Easy, "kg-cn-e-01", "“山”字共有几画？", new string[] { "2", "3", "4", "5" }, 1, "看看每一笔从哪里开始。", "“山”字共有 3 画。");
            Add(items, GradeBands.Kindergarten, Subjects.Math, Difficulties.Easy, "kg-math-e-01", "2 + 3 = ?", new string[] { "4", "5", "6", "7" }, 1, "从 2 往后数 3 个数。", "2 + 3 = 5。");
            Add(items, GradeBands.Kindergarten, Subjects.English, Difficulties.Easy, "kg-en-e-01", "“cat”对应哪个意思？", new string[] { "狗", "猫", "鸟", "鱼" }, 1, "它会“喵喵”叫。", "cat 的意思是猫。");

            Add(items, GradeBands.PrimaryLower, Subjects.Chinese, Difficulties.Easy, "pl-cn-e-01", "下面哪个字读音是“shui”？", new string[] { "火", "水", "木", "土" }, 1, "和喝的东西有关。", "“水”的拼音是 shui。");
            Add(items, GradeBands.PrimaryLower, Subjects.Chinese, Difficulties.Medium, "pl-cn-m-01", "“高兴”的反义词更接近哪一个？", new string[] { "快乐", "难过", "明亮", "认真" }, 1, "想一想心情相反。", "“高兴”的反义词更接近“难过”。");
            Add(items, GradeBands.PrimaryLower, Subjects.Math, Difficulties.Easy, "pl-math-e-01", "8 - 3 = ?", new string[] { "4", "5", "6", "7" }, 1, "从 8 往前数 3 个数。", "8 - 3 = 5。");
            Add(items, GradeBands.PrimaryLower, Subjects.Math, Difficulties.Medium, "pl-math-m-01", "一个长方形长 6 厘米，宽 2 厘米，周长是多少？", new string[] { "8 厘米", "12 厘米", "16 厘米", "24 厘米" }, 2, "周长是两条长和两条宽的总和。", "(6 + 2) × 2 = 16。");
            Add(items, GradeBands.PrimaryLower, Subjects.English, Difficulties.Easy, "pl-en-e-01", "“book”对应哪个中文？", new string[] { "书", "桌子", "苹果", "学校" }, 0, "平时上学会用到。", "book 的意思是书。");
            Add(items, GradeBands.PrimaryLower, Subjects.English, Difficulties.Medium, "pl-en-m-01", "Which one is a color?", new string[] { "red", "run", "book", "jump" }, 0, "它是颜色。", "red 是颜色。");

            Add(items, GradeBands.PrimaryUpper, Subjects.Chinese, Difficulties.Easy, "pu-cn-e-01", "“专心致志”中“致”的意思更接近哪一个？", new string[] { "送给", "达到", "文字", "招呼" }, 1, "和集中到某处有关。", "这里的“致”表示达到、集中。");
            Add(items, GradeBands.PrimaryUpper, Subjects.Chinese, Difficulties.Medium, "pu-cn-m-01", "下面哪一句使用了比喻？", new string[] { "风轻轻吹过树梢。", "老师像园丁一样培育我们。", "他今天去了图书馆。", "教室里很安静。" }, 1, "注意有没有“像”。", "“老师像园丁一样培育我们”使用了比喻。");
            Add(items, GradeBands.PrimaryUpper, Subjects.Chinese, Difficulties.Hard, "pu-cn-h-01", "“欲穷千里目，更上一层楼”表达的意思更接近哪项？", new string[] { "多睡觉", "多吃饭", "想看得更远要站得更高", "要去爬山" }, 2, "和“看得更远”有关。", "它表达了想看得更远，需要站得更高。");
            Add(items, GradeBands.PrimaryUpper, Subjects.Math, Difficulties.Easy, "pu-math-e-01", "0.5 + 0.25 = ?", new string[] { "0.65", "0.70", "0.75", "0.80" }, 2, "小数点对齐。", "0.5 + 0.25 = 0.75。");
            Add(items, GradeBands.PrimaryUpper, Subjects.Math, Difficulties.Medium, "pu-math-m-01", "一个长方形长 8 厘米，宽 5 厘米，面积是多少？", new string[] { "13 平方厘米", "26 平方厘米", "40 平方厘米", "80 平方厘米" }, 2, "面积 = 长 × 宽。", "8 × 5 = 40。");
            Add(items, GradeBands.PrimaryUpper, Subjects.Math, Difficulties.Hard, "pu-math-h-01", "一根绳子长 12 米，用去它的 1/3，还剩多少米？", new string[] { "4 米", "6 米", "8 米", "9 米" }, 2, "先算用去了多少。", "12 × 1/3 = 4，用后还剩 8 米。");
            Add(items, GradeBands.PrimaryUpper, Subjects.English, Difficulties.Easy, "pu-en-e-01", "“I go to school by bus.” 中 “by bus” 的意思是？", new string[] { "在公交车上", "乘公交车", "去公交站", "修公交车" }, 1, "表示交通方式。", "by bus 表示乘公交车。");
            Add(items, GradeBands.PrimaryUpper, Subjects.English, Difficulties.Medium, "pu-en-m-01", "Which sentence is correct?", new string[] { "She have a cat.", "She has a cat.", "She haves a cat.", "She having a cat." }, 1, "第三人称单数。", "主语是 She，动词应使用 has。");
            Add(items, GradeBands.PrimaryUpper, Subjects.English, Difficulties.Hard, "pu-en-h-01", "Choose the best answer: “There ____ two books on the desk.”", new string[] { "is", "am", "are", "be" }, 2, "主语是复数。", "two books 是复数，因此用 are。");

            Add(items, GradeBands.JuniorHigh, Subjects.Chinese, Difficulties.Medium, "jh-cn-m-01", "下列词语中，没有错别字的是哪一项？", new string[] { "迫不急待", "一丝不苟", "再接再励", "谈笑风声" }, 1, "看成语有没有常见误写。", "正确写法是一丝不苟。");
            Add(items, GradeBands.JuniorHigh, Subjects.Chinese, Difficulties.Hard, "jh-cn-h-01", "下列句子中，没有语病的是哪一句？", new string[] { "通过努力，使他取得了进步。", "我们要防止类似事故不再发生。", "同学们认真完成了老师布置的作业。", "这本书大概大约有三百页。" }, 2, "留意重复和成分残缺。", "“同学们认真完成了老师布置的作业”没有语病。");
            Add(items, GradeBands.JuniorHigh, Subjects.Math, Difficulties.Medium, "jh-math-m-01", "解方程：2x + 3 = 11，x = ?", new string[] { "2", "3", "4", "5" }, 2, "先移项，再除以系数。", "2x = 8，所以 x = 4。");
            Add(items, GradeBands.JuniorHigh, Subjects.Math, Difficulties.Hard, "jh-math-h-01", "若 a:b = 2:3，且 a + b = 25，则 a = ?", new string[] { "10", "12", "15", "18" }, 0, "把总份数先算出来。", "总份数是 5 份，每份 5，所以 a = 10。");
            Add(items, GradeBands.JuniorHigh, Subjects.English, Difficulties.Medium, "jh-en-m-01", "If it ____ tomorrow, we will stay at home.", new string[] { "rain", "rains", "rained", "will rain" }, 1, "if 条件句常用一般现在时表将来。", "主句用 will stay，从句用 rains。");
            Add(items, GradeBands.JuniorHigh, Subjects.English, Difficulties.Hard, "jh-en-h-01", "Choose the best answer: He is good at ____ basketball.", new string[] { "play", "to play", "playing", "played" }, 2, "be good at 后接动名词。", "be good at 后面接 playing。");

            Add(items, GradeBands.SeniorHigh, Subjects.Chinese, Difficulties.Medium, "sh-cn-m-01", "下列加点成语使用恰当的是哪一项？", new string[] { "这座城市交通发达，四通八达。", "他做事总是马马虎虎，却被大家赞为精益求精。", "听到这个消息，他高兴得忍俊不禁地哭了。", "课堂上大家沉默不语，场面热火朝天。" }, 0, "留意词义是否和语境一致。", "“四通八达”用于形容交通便利，使用恰当。");
            Add(items, GradeBands.SeniorHigh, Subjects.Chinese, Difficulties.Hard, "sh-cn-h-01", "“不以物喜，不以己悲”体现的核心态度更接近哪项？", new string[] { "随遇而安", "宠辱不惊", "锋芒毕露", "盲目乐观" }, 1, "强调内心稳定。", "这句话体现的是宠辱不惊、保持平和。");
            Add(items, GradeBands.SeniorHigh, Subjects.Math, Difficulties.Medium, "sh-math-m-01", "已知一次函数 y = 2x + 1，当 x = 3 时，y = ?", new string[] { "5", "6", "7", "8" }, 2, "把 x = 3 代入。", "2 × 3 + 1 = 7。");
            Add(items, GradeBands.SeniorHigh, Subjects.Math, Difficulties.Hard, "sh-math-h-01", "函数 y = x² - 4x + 3 的顶点横坐标是？", new string[] { "1", "2", "3", "4" }, 1, "顶点横坐标公式是 -b / 2a。", "a = 1, b = -4，所以横坐标是 2。");
            Add(items, GradeBands.SeniorHigh, Subjects.English, Difficulties.Medium, "sh-en-m-01", "Choose the correct word: The book, together with the pens, ____ on the desk.", new string[] { "are", "were", "is", "be" }, 2, "主语是 The book。", "真正主语是 The book，所以用 is。");
            Add(items, GradeBands.SeniorHigh, Subjects.English, Difficulties.Hard, "sh-en-h-01", "Choose the best word: “He insisted ____ paying for the meal.”", new string[] { "on", "at", "for", "to" }, 0, "固定搭配。", "固定搭配是 insist on doing sth.");

            return items;
        }

        private static void Add(List<QuestionItem> items, string gradeBand, string subject, string difficulty, string id, string prompt, string[] options, int answerIndex, string hint, string explanation)
        {
            items.Add(new QuestionItem
            {
                Id = id,
                GradeBand = gradeBand,
                Subject = subject,
                Difficulty = difficulty,
                Prompt = prompt,
                Options = options,
                AnswerIndex = answerIndex,
                Hint = hint,
                Explanation = explanation,
                ReviewStatus = "approved"
            });
        }
    }
}
