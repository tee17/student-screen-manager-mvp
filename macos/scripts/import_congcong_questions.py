#!/usr/bin/env python3
import argparse
import collections
import glob
import html
import json
import os
import re
import tempfile

CN_GRADES = {"一": 1, "二": 2, "三": 3, "四": 4, "五": 5, "六": 6}
SUBJECTS = {"math": "数学", "chinese": "语文", "english": "英语"}
SUBJECT_CODES = {"数学": "math", "语文": "cn", "英语": "en"}
DIFFICULTIES = ["easy", "medium", "hard"]
TRUE_VALUES = {"对", "正确", "√", "true", "t"}
FALSE_VALUES = {"错", "错误", "×", "false", "f"}


def extract_grade(text):
    for cn, grade in CN_GRADES.items():
        if f"{cn}年级" in text:
            return grade
    patterns = [
        r"Grade\s*([1-6])",
        r"Primary\s+English\s+([1-6])[AB]?",
        r"English\s+([1-6])[AB]\b",
        r"\(([1-6])[AB]\)",
        r"Book\s*([1-6])[AB]\b",
    ]
    for pattern in patterns:
        match = re.search(pattern, text, re.IGNORECASE)
        if match:
            return int(match.group(1))
    return None


def clean_text(value):
    text = html.unescape(str(value or ""))
    text = re.sub(r"<[^>]+>", "", text)
    text = text.replace("\u00a0", " ").replace("　", " ")
    text = re.sub(r"\\frac\{([^{}]+)\}\{([^{}]+)\}", r"\1/\2", text)
    replacements = {
        r"\times": "×",
        r"\div": "÷",
        r"\pi": "π",
        r"\sqrt": "√",
        r"\degree": "°",
        r"\circ": "°",
        r"\approx": "≈",
        r"\leq": "≤",
        r"\le": "≤",
        r"\geq": "≥",
        r"\ge": "≥",
        r"\neq": "≠",
        r"\left": "",
        r"\right": "",
        r"\(": "",
        r"\)": "",
        r"\[": "",
        r"\]": "",
        "$": "",
    }
    for source, target in replacements.items():
        text = text.replace(source, target)
    text = re.sub(r"(?<![A-Za-z])imes(?![A-Za-z])", "×", text)
    return re.sub(r"\s+", " ", text).strip()


def strip_option_label(value):
    text = clean_text(value)
    match = re.match(r"^([A-H])\s*[\.、．:：)）]\s*(.+)$", text)
    return match.group(2).strip() if match else text


def map_difficulty(source_difficulty, grade):
    try:
        value = int(source_difficulty)
    except (TypeError, ValueError):
        value = 1
    if grade <= 3:
        return "easy" if value <= 1 else "medium"
    if value <= 1:
        return "easy"
    if value == 2:
        return "medium"
    return "hard"


def match_choice_answer(answer, options):
    raw = clean_text(answer)
    if not raw:
        return None
    letter = re.fullmatch(r"([A-H])", raw, re.IGNORECASE)
    if letter:
        index = ord(letter.group(1).upper()) - ord("A")
        return index if 0 <= index < len(options) else None
    labeled = re.fullmatch(r"([A-H])\s*[\.、．:：)）]\s*(.+)", raw, re.IGNORECASE)
    if labeled:
        index = ord(labeled.group(1).upper()) - ord("A")
        if 0 <= index < len(options):
            return index
        raw = labeled.group(2).strip()
    folded = raw.casefold()
    for index, option in enumerate(options):
        if option.casefold() == folded:
            return index
    return None


def convert_question(subject, grade, source, source_id):
    question_type = source.get("type")
    prompt = clean_text(source.get("question"))
    explanation = clean_text(source.get("explanation"))
    if not prompt or not explanation:
        return None, "missing_text"
    if not 4 <= len(prompt) <= 180:
        return None, "prompt_length"
    if len(explanation) > 500:
        return None, "explanation_length"
    if re.search(r"如图|下图|右图|左图|上图|图中|见图|【图】|<img", prompt, re.IGNORECASE):
        return None, "image_reference"

    if question_type == "true_false":
        answer = clean_text(source.get("answer")).casefold()
        if answer in TRUE_VALUES:
            answer_index = 0
        elif answer in FALSE_VALUES:
            answer_index = 1
        else:
            return None, "true_false_answer"
        options = ["对", "错"]
    elif question_type == "choice":
        options = [strip_option_label(item) for item in source.get("options", [])]
        if not 2 <= len(options) <= 8:
            return None, "option_count"
        if any(not option or len(option) > 100 for option in options):
            return None, "option_text"
        if len({option.casefold() for option in options}) != len(options):
            return None, "duplicate_options"
        answer_index = match_choice_answer(source.get("answer"), options)
        if answer_index is None:
            return None, "answer_mismatch"
    else:
        return None, "unsupported_type"

    difficulty = map_difficulty(source.get("difficulty"), grade)
    grade_band = "小学低年级" if grade <= 3 else "小学高年级"
    knowledge_point = clean_text(source.get("knowledge_point"))
    return {
        "id": source_id,
        "gradeBand": grade_band,
        "subject": subject,
        "difficulty": difficulty,
        "prompt": prompt,
        "options": options,
        "answerIndex": answer_index,
        "hint": f"知识点：{knowledge_point}" if knowledge_point else "",
        "explanation": explanation,
        "reviewStatus": "imported",
    }, None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--version", default="congcong-v1.8.3-2026-11-28")
    args = parser.parse_args()

    converted = []
    seen = set()
    skipped = collections.Counter()
    per_file = collections.Counter()

    for subject_dir, subject in SUBJECTS.items():
        files = sorted(glob.glob(os.path.join(args.source, subject_dir, "quizzes", "*.json")))
        for file_path in files:
            with open(file_path, "r", encoding="utf-8") as handle:
                data = json.load(handle)
            grade = extract_grade(data.get("textbook", ""))
            if grade is None:
                skipped["unknown_grade"] += 1
                continue
            for section_name in ("unit_test", "exam"):
                section = data.get(section_name) or {}
                for source_question in section.get("questions", []):
                    item, reason = convert_question(subject, grade, source_question, "pending")
                    if reason:
                        skipped[reason] += 1
                        continue
                    key = (
                        grade,
                        subject,
                        item["prompt"].casefold(),
                        tuple(option.casefold() for option in item["options"]),
                    )
                    if key in seen:
                        skipped["duplicate"] += 1
                        continue
                    seen.add(key)
                    converted.append((grade, subject, item))
                    per_file[(subject, grade)] += 1

    subject_order = {value: index for index, value in enumerate(SUBJECTS.values())}
    difficulty_order = {value: index for index, value in enumerate(DIFFICULTIES)}
    converted.sort(key=lambda entry: (
        entry[0],
        subject_order[entry[1]],
        difficulty_order[entry[2]["difficulty"]],
        entry[2]["prompt"],
    ))

    counters = collections.Counter()
    output = []
    for grade, subject, item in converted:
        difficulty = item["difficulty"]
        counters[(subject, grade, difficulty)] += 1
        code = SUBJECT_CODES[subject]
        diff_code = {"easy": "e", "medium": "m", "hard": "h"}[difficulty]
        item["id"] = f"cc-{code}-g{grade}-{diff_code}-{counters[(subject, grade, difficulty)]:05d}"
        output.append(item)

    output_dir = os.path.dirname(os.path.abspath(args.output))
    os.makedirs(output_dir, exist_ok=True)
    fd, temp_path = tempfile.mkstemp(prefix=".congcong-", suffix=".json", dir=output_dir)
    with os.fdopen(fd, "w", encoding="utf-8") as handle:
        json.dump(output, handle, ensure_ascii=False, separators=(",", ":"))
        handle.write("\n")
    os.replace(temp_path, args.output)
    os.chmod(args.output, 0o644)

    print(f"version={args.version}")
    print(f"output={args.output}")
    print(f"questions={len(output)}")
    print(f"bytes={os.path.getsize(args.output)}")
    print("skipped=" + json.dumps(dict(sorted(skipped.items())), ensure_ascii=False))
    for grade in range(1, 7):
        row = []
        for subject in SUBJECTS.values():
            count = sum(counters[(subject, grade, difficulty)] for difficulty in DIFFICULTIES)
            row.append(f"{subject}:{count}")
        print(f"grade{grade} " + " ".join(row))


if __name__ == "__main__":
    main()
