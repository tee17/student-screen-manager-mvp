from __future__ import annotations

import random
from typing import Any


QUESTION_BANK: list[dict[str, Any]] = [
    {
        "grade_band": "小学低年级",
        "subject": "数学",
        "difficulty": "easy",
        "prompt": "3 + 5 = ?",
        "choices": ["6", "7", "8", "9"],
        "answer": 2,
        "hint": "先从 3 往后数 5 个数。",
        "explanation": "3 加 5 等于 8。",
    },
    {
        "grade_band": "小学低年级",
        "subject": "语文",
        "difficulty": "easy",
        "prompt": "下面哪个字读音是“shuǐ”？",
        "choices": ["火", "水", "木", "土"],
        "answer": 1,
        "hint": "和喝水有关。",
        "explanation": "“水”的拼音是 shuǐ。",
    },
    {
        "grade_band": "小学低年级",
        "subject": "英语",
        "difficulty": "easy",
        "prompt": "“apple” 对应哪个中文？",
        "choices": ["香蕉", "苹果", "橙子", "葡萄"],
        "answer": 1,
        "hint": "是一种常见水果。",
        "explanation": "apple 的中文是苹果。",
    },
    {
        "grade_band": "小学高年级",
        "subject": "数学",
        "difficulty": "easy",
        "prompt": "0.5 + 0.25 = ?",
        "choices": ["0.65", "0.70", "0.75", "0.80"],
        "answer": 2,
        "hint": "把小数对齐后相加。",
        "explanation": "0.5 + 0.25 = 0.75。",
    },
    {
        "grade_band": "小学高年级",
        "subject": "数学",
        "difficulty": "medium",
        "prompt": "一个长方形长 8 厘米，宽 5 厘米，面积是多少？",
        "choices": ["13 平方厘米", "26 平方厘米", "40 平方厘米", "80 平方厘米"],
        "answer": 2,
        "hint": "面积 = 长 × 宽。",
        "explanation": "8 × 5 = 40 平方厘米。",
    },
    {
        "grade_band": "小学高年级",
        "subject": "数学",
        "difficulty": "hard",
        "prompt": "一根绳子长 12 米，用去它的 1/3，还剩多少米？",
        "choices": ["4 米", "6 米", "8 米", "9 米"],
        "answer": 2,
        "hint": "先求用去了多少，再用总长减掉。",
        "explanation": "12 × 1/3 = 4 米，用后还剩 8 米。",
    },
    {
        "grade_band": "小学高年级",
        "subject": "语文",
        "difficulty": "easy",
        "prompt": "“专心致志”中“致”的意思最接近哪个？",
        "choices": ["达到", "送给", "招引", "文字"],
        "answer": 0,
        "hint": "和“集中到某处”有关。",
        "explanation": "“专心致志”里的“致”表示达到、集中。",
    },
    {
        "grade_band": "小学高年级",
        "subject": "语文",
        "difficulty": "medium",
        "prompt": "下面哪句使用了比喻？",
        "choices": [
            "风轻轻吹过树梢。",
            "老师像园丁一样培育我们。",
            "他今天去图书馆了。",
            "教室里很安静。",
        ],
        "answer": 1,
        "hint": "注意句子里是否有“像”。",
        "explanation": "“老师像园丁一样培育我们”是比喻句。",
    },
    {
        "grade_band": "小学高年级",
        "subject": "语文",
        "difficulty": "hard",
        "prompt": "“欲穷千里目，更上一层楼”表达的意思更接近哪项？",
        "choices": ["要多睡觉", "要多吃饭", "想看得更远要站得更高", "要爬山"],
        "answer": 2,
        "hint": "和“想看得远”有关。",
        "explanation": "这句诗表达了想看得更远，需要站得更高。",
    },
    {
        "grade_band": "小学高年级",
        "subject": "英语",
        "difficulty": "easy",
        "prompt": "“I go to school by bus.” 中 “by bus” 的意思是？",
        "choices": ["在公交车上", "乘公交车", "去公交站", "修公交车"],
        "answer": 1,
        "hint": "表示交通方式。",
        "explanation": "by bus 表示乘公交车。",
    },
    {
        "grade_band": "小学高年级",
        "subject": "英语",
        "difficulty": "medium",
        "prompt": "Which sentence is correct?",
        "choices": ["She have a cat.", "She has a cat.", "She haves a cat.", "She having a cat."],
        "answer": 1,
        "hint": "第三人称单数现在时要注意动词变化。",
        "explanation": "主语是 She，动词应使用 has。",
    },
    {
        "grade_band": "小学高年级",
        "subject": "英语",
        "difficulty": "hard",
        "prompt": "Choose the best answer: “There ____ two books on the desk.”",
        "choices": ["is", "am", "are", "be"],
        "answer": 2,
        "hint": "主语是复数。",
        "explanation": "two books 是复数，因此使用 are。",
    },
    {
        "grade_band": "初中",
        "subject": "数学",
        "difficulty": "medium",
        "prompt": "解方程：2x + 3 = 11，x = ?",
        "choices": ["2", "3", "4", "5"],
        "answer": 2,
        "hint": "先移项，再除以系数。",
        "explanation": "2x = 8，因此 x = 4。",
    },
    {
        "grade_band": "初中",
        "subject": "语文",
        "difficulty": "medium",
        "prompt": "下列词语中，没有错别字的是哪一项？",
        "choices": ["迫不急待", "一丝不苟", "再接再励", "谈笑风声"],
        "answer": 1,
        "hint": "看看成语有没有常见误写。",
        "explanation": "正确写法是“一丝不苟”。",
    },
    {
        "grade_band": "初中",
        "subject": "英语",
        "difficulty": "medium",
        "prompt": "If it ____ tomorrow, we will stay at home.",
        "choices": ["rain", "rains", "rained", "will rain"],
        "answer": 1,
        "hint": "if 引导的条件状语从句通常用一般现在时表将来。",
        "explanation": "主句用 will stay，从句用 rains。",
    },
    {
        "grade_band": "高中",
        "subject": "数学",
        "difficulty": "hard",
        "prompt": "函数 y = 2x + 1 中，当 x = 3 时，y = ?",
        "choices": ["5", "6", "7", "8"],
        "answer": 2,
        "hint": "把 x = 3 代入表达式。",
        "explanation": "2 × 3 + 1 = 7。",
    },
    {
        "grade_band": "高中",
        "subject": "语文",
        "difficulty": "hard",
        "prompt": "“不以物喜，不以己悲”体现的核心态度更接近哪项？",
        "choices": ["随遇而安", "宠辱不惊", "锋芒毕露", "盲目乐观"],
        "answer": 1,
        "hint": "强调内心稳定，不被外界轻易左右。",
        "explanation": "这句话体现的是宠辱不惊、保持内心平和。",
    },
    {
        "grade_band": "高中",
        "subject": "英语",
        "difficulty": "hard",
        "prompt": "Choose the best word: “He insisted ____ paying for the meal.”",
        "choices": ["on", "at", "for", "to"],
        "answer": 0,
        "hint": "insist 常搭配介词 on。",
        "explanation": "固定搭配是 insist on doing sth.",
    },
]


def draw_question(
    grade_band: str,
    subject: str,
    difficulty: str,
    used_prompts: set[str] | None = None,
) -> dict[str, Any]:
    candidates = [
        item
        for item in QUESTION_BANK
        if item["grade_band"] == grade_band
        and item["subject"] == subject
        and item["difficulty"] == difficulty
    ]
    if not candidates:
        candidates = [
            item
            for item in QUESTION_BANK
            if item["subject"] == subject and item["difficulty"] == difficulty
        ]
    if used_prompts:
        fresh = [item for item in candidates if item["prompt"] not in used_prompts]
        if fresh:
            candidates = fresh
    return dict(random.choice(candidates))
