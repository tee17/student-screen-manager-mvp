from __future__ import annotations

import time
import tkinter as tk
from pathlib import Path
from tkinter import messagebox, ttk

from .config import APP_NAME, APP_VERSION, user_data_file
from .services import ScreenTimeController
from .store import AppStore, DIFFICULTIES, GRADE_BANDS, SUBJECTS


class ScreenManagerApp:
    def __init__(self, root: tk.Tk) -> None:
        self.root = root
        self.project_dir = Path(__file__).resolve().parent.parent
        self.controller = ScreenTimeController(
            AppStore(user_data_file())
        )
        self.last_tick = time.monotonic()
        self.last_save = time.monotonic()
        self.lock_window: tk.Toplevel | None = None
        self.quiz_answer_var = tk.IntVar(value=-1)
        self.lock_message_var = tk.StringVar()
        self.lock_status_var = tk.StringVar()
        self.rest_status_var = tk.StringVar()
        self.quiz_question_var = tk.StringVar()
        self.quiz_hint_var = tk.StringVar()
        self.quiz_subject_var = tk.StringVar(value=self.controller.state["rules"]["enabled_subjects"][0])
        self.quiz_difficulty_var = tk.StringVar(value="easy")
        self.parent_unlock_password_var = tk.StringVar()
        self.student_vars: dict[str, tk.StringVar] = {}
        self.report_vars: dict[str, tk.StringVar] = {}
        self.setting_vars: dict[str, tk.Variable] = {}
        self.subject_toggle_vars: dict[str, tk.BooleanVar] = {}
        self.lock_question_buttons: list[ttk.Radiobutton] = []
        self.lock_question_frame: ttk.LabelFrame | None = None
        self.event_listbox: tk.Listbox | None = None
        self.report_tree: ttk.Treeview | None = None
        self.report_error_text: tk.Text | None = None
        self._configure_root()
        self._build_styles()
        self._build_layout()
        self.refresh_all()
        self.root.after(1000, self._heartbeat)

    def _configure_root(self) -> None:
        self.root.title(f"{APP_NAME} {APP_VERSION}")
        self.root.geometry("1280x860")
        self.root.minsize(1100, 760)
        self.root.configure(bg="#f5efe6")

    def _build_styles(self) -> None:
        style = ttk.Style()
        style.theme_use("clam")
        style.configure("TNotebook", background="#f5efe6", borderwidth=0)
        style.configure("TNotebook.Tab", padding=(18, 10), font=("Microsoft YaHei UI", 11))
        style.configure("Card.TFrame", background="#fffdf8", relief="flat")
        style.configure("CardTitle.TLabel", background="#fffdf8", foreground="#5a3e36", font=("Microsoft YaHei UI", 11, "bold"))
        style.configure("Hero.TLabel", background="#f5efe6", foreground="#1b4332", font=("Microsoft YaHei UI", 24, "bold"))
        style.configure("Muted.TLabel", background="#f5efe6", foreground="#6b705c", font=("Microsoft YaHei UI", 10))
        style.configure("Metric.TLabel", background="#fffdf8", foreground="#0b3c49", font=("Microsoft YaHei UI", 18, "bold"))
        style.configure("Section.TLabelframe", background="#fffdf8")
        style.configure("Section.TLabelframe.Label", background="#fffdf8", foreground="#5a3e36", font=("Microsoft YaHei UI", 10, "bold"))
        style.configure("Primary.TButton", font=("Microsoft YaHei UI", 10, "bold"))

    def _build_layout(self) -> None:
        container = tk.Frame(self.root, bg="#f5efe6")
        container.pack(fill="both", expand=True, padx=20, pady=20)

        header = tk.Frame(container, bg="#f5efe6")
        header.pack(fill="x", pady=(0, 16))
        ttk.Label(header, text=f"{APP_NAME} {APP_VERSION}", style="Hero.TLabel").pack(anchor="w")
        ttk.Label(
            header,
            text="聚焦学生端闭环、家长配置、知识解锁和基础统计的本地演示版。",
            style="Muted.TLabel",
        ).pack(anchor="w", pady=(4, 0))

        notebook = ttk.Notebook(container)
        notebook.pack(fill="both", expand=True)

        student_tab = ttk.Frame(notebook)
        parent_tab = ttk.Frame(notebook)
        report_tab = ttk.Frame(notebook)
        about_tab = ttk.Frame(notebook)
        notebook.add(student_tab, text="学生端")
        notebook.add(parent_tab, text="家长端")
        notebook.add(report_tab, text="统计报表")
        notebook.add(about_tab, text="MVP 说明")

        self._build_student_tab(student_tab)
        self._build_parent_tab(parent_tab)
        self._build_report_tab(report_tab)
        self._build_about_tab(about_tab)

    def _build_student_tab(self, tab: ttk.Frame) -> None:
        tab.columnconfigure(0, weight=3)
        tab.columnconfigure(1, weight=2)
        for row in range(2):
            tab.rowconfigure(row, weight=1)

        status_frame = ttk.LabelFrame(tab, text="当前状态", style="Section.TLabelframe")
        status_frame.grid(row=0, column=0, sticky="nsew", padx=(0, 12), pady=(0, 12))
        status_frame.columnconfigure(0, weight=1)
        status_frame.columnconfigure(1, weight=1)

        for key in [
            ("child_name", "学生"),
            ("grade_band", "学段"),
            ("today_usage", "今日使用"),
            ("current_session", "本次连续使用"),
            ("session_remaining", "本轮剩余"),
            ("daily_remaining", "今日剩余"),
            ("bonus_today", "今日解锁奖励"),
            ("status_text", "系统状态"),
        ]:
            self.student_vars[key[0]] = tk.StringVar()

        labels = [
            ("学生", "child_name"),
            ("学段", "grade_band"),
            ("今日使用", "today_usage"),
            ("本次连续使用", "current_session"),
            ("本轮剩余", "session_remaining"),
            ("今日剩余", "daily_remaining"),
            ("今日解锁奖励", "bonus_today"),
            ("系统状态", "status_text"),
        ]
        for index, (title, field) in enumerate(labels):
            card = ttk.Frame(status_frame, style="Card.TFrame", padding=14)
            row = index // 2
            col = index % 2
            card.grid(row=row, column=col, sticky="nsew", padx=8, pady=8)
            status_frame.rowconfigure(row, weight=1)
            ttk.Label(card, text=title, style="CardTitle.TLabel").pack(anchor="w")
            ttk.Label(card, textvariable=self.student_vars[field], style="Metric.TLabel").pack(anchor="w", pady=(10, 0))

        summary_frame = ttk.LabelFrame(tab, text="规则与提示", style="Section.TLabelframe")
        summary_frame.grid(row=1, column=0, sticky="nsew", padx=(0, 12))
        summary_frame.columnconfigure(0, weight=1)
        self.student_vars["rules_summary"] = tk.StringVar()
        self.student_vars["lock_message"] = tk.StringVar()
        self.student_vars["rest_remaining"] = tk.StringVar()

        ttk.Label(summary_frame, text="当前规则", style="CardTitle.TLabel").grid(row=0, column=0, sticky="w", padx=14, pady=(14, 4))
        ttk.Label(summary_frame, textvariable=self.student_vars["rules_summary"], background="#fffdf8", foreground="#264653", font=("Microsoft YaHei UI", 11)).grid(row=1, column=0, sticky="w", padx=14)
        ttk.Label(summary_frame, text="最新系统提示", style="CardTitle.TLabel").grid(row=2, column=0, sticky="w", padx=14, pady=(16, 4))
        ttk.Label(summary_frame, textvariable=self.student_vars["lock_message"], background="#fffdf8", foreground="#9c6644", wraplength=620, justify="left", font=("Microsoft YaHei UI", 11)).grid(row=3, column=0, sticky="w", padx=14)
        ttk.Label(summary_frame, text="休息倒计时", style="CardTitle.TLabel").grid(row=4, column=0, sticky="w", padx=14, pady=(16, 4))
        ttk.Label(summary_frame, textvariable=self.student_vars["rest_remaining"], background="#fffdf8", foreground="#1d3557", font=("Microsoft YaHei UI", 11)).grid(row=5, column=0, sticky="w", padx=14, pady=(0, 14))

        side_frame = ttk.LabelFrame(tab, text="演示与动态", style="Section.TLabelframe")
        side_frame.grid(row=0, column=1, rowspan=2, sticky="nsew")
        side_frame.rowconfigure(2, weight=1)
        side_frame.columnconfigure(0, weight=1)

        action_wrap = ttk.Frame(side_frame, style="Card.TFrame", padding=14)
        action_wrap.grid(row=0, column=0, sticky="ew", padx=10, pady=10)
        ttk.Label(action_wrap, text="演示快捷操作", style="CardTitle.TLabel").pack(anchor="w")
        ttk.Button(action_wrap, text="模拟使用 5 分钟", command=lambda: self._simulate_usage(5), style="Primary.TButton").pack(fill="x", pady=(10, 8))
        ttk.Button(action_wrap, text="模拟使用 15 分钟", command=lambda: self._simulate_usage(15)).pack(fill="x", pady=4)
        ttk.Button(action_wrap, text="立即触发锁屏", command=self._force_lock).pack(fill="x", pady=4)
        ttk.Button(action_wrap, text="重置今日统计", command=self._reset_today).pack(fill="x", pady=4)

        ttk.Label(side_frame, text="最近事件", style="CardTitle.TLabel").grid(row=1, column=0, sticky="w", padx=14, pady=(4, 0))
        self.event_listbox = tk.Listbox(
            side_frame,
            bg="#fffdf8",
            fg="#3a3a3a",
            font=("Microsoft YaHei UI", 10),
            activestyle="none",
            relief="flat",
            borderwidth=0,
        )
        self.event_listbox.grid(row=2, column=0, sticky="nsew", padx=10, pady=(8, 10))

    def _build_parent_tab(self, tab: ttk.Frame) -> None:
        tab.columnconfigure(0, weight=2)
        tab.columnconfigure(1, weight=1)
        tab.rowconfigure(0, weight=1)

        form = ttk.LabelFrame(tab, text="家长配置", style="Section.TLabelframe")
        form.grid(row=0, column=0, sticky="nsew", padx=(0, 12))
        for i in range(4):
            form.columnconfigure(i, weight=1)

        state = self.controller.state
        profile = state["profile"]
        rules = state["rules"]
        defaults = {
            "child_name": tk.StringVar(value=profile["child_name"]),
            "grade_band": tk.StringVar(value=profile["grade_band"]),
            "age": tk.IntVar(value=profile["age"]),
            "reminder_minutes": tk.IntVar(value=rules["reminder_minutes"]),
            "lock_minutes": tk.IntVar(value=rules["lock_minutes"]),
            "daily_limit_minutes": tk.IntVar(value=rules["daily_limit_minutes"]),
            "rest_minutes": tk.IntVar(value=rules["rest_minutes"]),
            "parent_unlock_minutes": tk.IntVar(value=rules["parent_unlock_minutes"]),
            "max_retries": tk.IntVar(value=rules["max_retries"]),
            "allow_hints": tk.BooleanVar(value=rules["allow_hints"]),
            "parent_password": tk.StringVar(value=rules["parent_password"]),
            "quiet_hours_enabled": tk.BooleanVar(value=rules["quiet_hours_enabled"]),
            "quiet_hours_start": tk.StringVar(value=rules["quiet_hours_start"]),
            "quiet_hours_end": tk.StringVar(value=rules["quiet_hours_end"]),
            "time_scale": tk.DoubleVar(value=rules["time_scale"]),
            "reward_easy": tk.IntVar(value=rules["unlock_rewards"]["easy"]),
            "reward_medium": tk.IntVar(value=rules["unlock_rewards"]["medium"]),
            "reward_hard": tk.IntVar(value=rules["unlock_rewards"]["hard"]),
        }
        self.setting_vars = defaults

        entries = [
            ("学生姓名", "child_name", 0, 0, "entry"),
            ("学段", "grade_band", 0, 1, "combo"),
            ("年龄", "age", 0, 2, "spin"),
            ("提醒阈值（分钟）", "reminder_minutes", 1, 0, "spin"),
            ("锁定阈值（分钟）", "lock_minutes", 1, 1, "spin"),
            ("每日总时长（分钟）", "daily_limit_minutes", 1, 2, "spin"),
            ("休息解锁时长（分钟）", "rest_minutes", 2, 0, "spin"),
            ("家长解锁追加时长", "parent_unlock_minutes", 2, 1, "spin"),
            ("最大重试次数", "max_retries", 2, 2, "spin"),
            ("简单题奖励", "reward_easy", 3, 0, "spin"),
            ("中等题奖励", "reward_medium", 3, 1, "spin"),
            ("困难题奖励", "reward_hard", 3, 2, "spin"),
            ("禁用时段开始", "quiet_hours_start", 4, 0, "entry"),
            ("禁用时段结束", "quiet_hours_end", 4, 1, "entry"),
            ("演示加速倍率", "time_scale", 4, 2, "entry"),
            ("家长密码", "parent_password", 5, 0, "entry"),
        ]

        for label, field, row, col, kind in entries:
            wrap = ttk.Frame(form, padding=10)
            wrap.grid(row=row, column=col, sticky="ew")
            ttk.Label(wrap, text=label, style="CardTitle.TLabel").pack(anchor="w")
            if kind == "combo":
                widget = ttk.Combobox(
                    wrap,
                    textvariable=self.setting_vars[field],
                    state="readonly",
                    values=GRADE_BANDS,
                )
            elif kind == "spin":
                widget = ttk.Spinbox(
                    wrap,
                    textvariable=self.setting_vars[field],
                    from_=0,
                    to=999,
                )
            else:
                widget = ttk.Entry(wrap, textvariable=self.setting_vars[field], show="*" if field == "parent_password" else "")
            widget.pack(fill="x", pady=(8, 0))

        options_frame = ttk.Frame(form, padding=10)
        options_frame.grid(row=5, column=1, columnspan=2, sticky="ew")
        ttk.Checkbutton(
            options_frame,
            text="启用题目提示",
            variable=self.setting_vars["allow_hints"],
        ).pack(anchor="w", pady=2)
        ttk.Checkbutton(
            options_frame,
            text="启用禁用时段",
            variable=self.setting_vars["quiet_hours_enabled"],
        ).pack(anchor="w", pady=2)

        subject_frame = ttk.LabelFrame(form, text="启用学科", style="Section.TLabelframe")
        subject_frame.grid(row=6, column=0, columnspan=3, sticky="ew", padx=10, pady=(6, 0))
        for subject in SUBJECTS:
            var = tk.BooleanVar(value=subject in rules["enabled_subjects"])
            self.subject_toggle_vars[subject] = var
            ttk.Checkbutton(subject_frame, text=subject, variable=var).pack(side="left", padx=12, pady=10)

        button_bar = ttk.Frame(form, padding=10)
        button_bar.grid(row=7, column=0, columnspan=3, sticky="ew")
        ttk.Button(button_bar, text="保存配置", command=self._save_settings, style="Primary.TButton").pack(side="left", padx=(0, 8))
        ttk.Button(button_bar, text="家长一键解锁", command=self._parent_unlock_from_panel).pack(side="left", padx=8)
        ttk.Button(button_bar, text="恢复今日初始状态", command=self._reset_today).pack(side="left", padx=8)

        side = ttk.LabelFrame(tab, text="配置说明", style="Section.TLabelframe")
        side.grid(row=0, column=1, sticky="nsew")
        note = (
            "1. MVP 以本地 JSON 存储数据，不依赖联网。\n"
            "2. 演示加速倍率用于加快测试：设置为 60 时，1 秒相当于 1 分钟。\n"
            "3. 禁用时段开启后，在该时间段只允许家长密码解锁。\n"
            "4. 家长一键解锁会在当前基础上追加一段可用时间。"
        )
        tk.Label(
            side,
            text=note,
            bg="#fffdf8",
            fg="#4f5d75",
            justify="left",
            anchor="nw",
            font=("Microsoft YaHei UI", 11),
            wraplength=320,
            padx=16,
            pady=16,
        ).pack(fill="both", expand=True)

    def _build_report_tab(self, tab: ttk.Frame) -> None:
        tab.columnconfigure(0, weight=1)
        tab.rowconfigure(2, weight=1)

        metrics = ttk.Frame(tab)
        metrics.grid(row=0, column=0, sticky="ew", pady=(0, 12))
        for idx in range(6):
            metrics.columnconfigure(idx, weight=1)

        metric_fields = [
            ("today_usage", "今日使用"),
            ("week_usage", "近 7 天使用"),
            ("unlock_success_rate", "解锁成功率"),
            ("unlock_total", "解锁总次数"),
            ("lock_total_today", "今日锁定次数"),
            ("anomaly_count", "异常记录数"),
        ]
        for key, _ in metric_fields:
            self.report_vars[key] = tk.StringVar()
        self.report_vars["settings_change_count"] = tk.StringVar()

        for idx, (field, title) in enumerate(metric_fields):
            card = ttk.Frame(metrics, style="Card.TFrame", padding=14)
            card.grid(row=0, column=idx, sticky="nsew", padx=6)
            ttk.Label(card, text=title, style="CardTitle.TLabel").pack(anchor="w")
            ttk.Label(card, textvariable=self.report_vars[field], style="Metric.TLabel").pack(anchor="w", pady=(12, 0))

        center = ttk.Frame(tab)
        center.grid(row=1, column=0, sticky="ew", pady=(0, 12))
        center.columnconfigure(0, weight=3)
        center.columnconfigure(1, weight=2)

        log_frame = ttk.LabelFrame(center, text="解锁记录", style="Section.TLabelframe")
        log_frame.grid(row=0, column=0, sticky="nsew", padx=(0, 12))
        columns = ("time", "subject", "difficulty", "result", "duration")
        self.report_tree = ttk.Treeview(log_frame, columns=columns, show="headings", height=10)
        for col, text in [
            ("time", "时间"),
            ("subject", "学科"),
            ("difficulty", "难度"),
            ("result", "结果"),
            ("duration", "耗时"),
        ]:
            self.report_tree.heading(col, text=text)
            self.report_tree.column(col, width=120, anchor="center")
        self.report_tree.pack(fill="both", expand=True, padx=10, pady=10)

        error_frame = ttk.LabelFrame(center, text="错题分布与配置变更", style="Section.TLabelframe")
        error_frame.grid(row=0, column=1, sticky="nsew")
        ttk.Label(error_frame, text="家长修改配置次数", style="CardTitle.TLabel").pack(anchor="w", padx=12, pady=(12, 2))
        ttk.Label(error_frame, textvariable=self.report_vars["settings_change_count"], style="Metric.TLabel").pack(anchor="w", padx=12)
        self.report_error_text = tk.Text(
            error_frame,
            height=12,
            bg="#fffdf8",
            fg="#3a3a3a",
            relief="flat",
            wrap="word",
            font=("Microsoft YaHei UI", 10),
        )
        self.report_error_text.pack(fill="both", expand=True, padx=12, pady=12)

        events_frame = ttk.LabelFrame(tab, text="最近事件日志", style="Section.TLabelframe")
        events_frame.grid(row=2, column=0, sticky="nsew")
        self.report_event_list = tk.Listbox(
            events_frame,
            bg="#fffdf8",
            fg="#3a3a3a",
            font=("Microsoft YaHei UI", 10),
            relief="flat",
            borderwidth=0,
        )
        self.report_event_list.pack(fill="both", expand=True, padx=10, pady=10)

    def _build_about_tab(self, tab: ttk.Frame) -> None:
        note = (
            "本版本是根据 PRD 快速实现的 Windows 本地 MVP，重点验证以下能力：\n\n"
            "1. 学生连续使用计时、提醒与锁屏闭环。\n"
            "2. 通过语文、数学、英语题目进行知识解锁。\n"
            "3. 家长端配置规则、临时解锁和重置统计。\n"
            "4. 本地 JSON 数据持久化与基础统计报表。\n\n"
            "当前未实现或仅做演示级实现的内容：\n"
            "- 系统级全局屏幕监控与多进程守护。\n"
            "- 多设备同步、云端账号体系与学校后台。\n"
            "- 完整题库管理、权限模型与日志告警中心。\n"
            "- 真正的系统级防绕过方案。\n\n"
            "如果后续继续开发，建议先把计时服务拆成后台守护进程，再补管理后台和题库运营工具。"
        )
        tk.Label(
            tab,
            text=note,
            bg="#f5efe6",
            fg="#38434f",
            justify="left",
            anchor="nw",
            font=("Microsoft YaHei UI", 11),
            wraplength=900,
            padx=20,
            pady=20,
        ).pack(fill="both", expand=True)

    def _save_settings(self) -> None:
        enabled_subjects = [subject for subject, var in self.subject_toggle_vars.items() if var.get()]
        if not enabled_subjects:
            messagebox.showwarning("无法保存", "至少需要启用一个学科。")
            return
        updates = {
            key: var.get() for key, var in self.setting_vars.items()
        }
        updates["enabled_subjects"] = enabled_subjects
        self.controller.update_settings(updates)
        self.controller.save()
        self.refresh_all()
        messagebox.showinfo("保存成功", "规则配置已更新。")

    def _parent_unlock_from_panel(self) -> None:
        password = self.setting_vars["parent_password"].get()
        ok, message = self.controller.unlock_with_parent_password(password)
        self.controller.save()
        self.refresh_all()
        if ok:
            messagebox.showinfo("解锁成功", message)
        else:
            messagebox.showwarning("解锁失败", message)

    def _simulate_usage(self, minutes: int) -> None:
        self.controller.simulate_usage_minutes(minutes)
        self.controller.save()
        self.refresh_all()

    def _force_lock(self) -> None:
        self.controller.force_lock()
        self.controller.save()
        self.refresh_all()

    def _reset_today(self) -> None:
        self.controller.reset_today()
        self.controller.save()
        self.refresh_all()
        messagebox.showinfo("已重置", "今日统计与锁定状态已重置。")

    def refresh_all(self) -> None:
        self._refresh_student_tab()
        self._refresh_report_tab()
        self._refresh_lock_screen()
        self._show_notifications()

    def _refresh_student_tab(self) -> None:
        snapshot = self.controller.dashboard_snapshot()
        for key, value in snapshot.items():
            if key in self.student_vars:
                self.student_vars[key].set(str(value))
        if self.event_listbox is not None:
            self.event_listbox.delete(0, tk.END)
            for event in reversed(snapshot["recent_events"]):
                self.event_listbox.insert(tk.END, f"[{event['timestamp']}] {event['message']}")

    def _refresh_report_tab(self) -> None:
        snapshot = self.controller.report_snapshot()
        for key, value in snapshot.items():
            if key in self.report_vars:
                self.report_vars[key].set(str(value))

        if self.report_tree is not None:
            for item in self.report_tree.get_children():
                self.report_tree.delete(item)
            for record in reversed(snapshot["unlock_records"]):
                self.report_tree.insert(
                    "",
                    tk.END,
                    values=(
                        record["timestamp"],
                        record["subject"],
                        DIFFICULTIES.get(record["difficulty"], record["difficulty"]),
                        "成功" if record["success"] else "失败",
                        f"{record['duration_seconds']:.1f}s",
                    ),
                )

        if self.report_error_text is not None:
            self.report_error_text.delete("1.0", tk.END)
            if snapshot["error_counts"]:
                for subject, count in snapshot["error_counts"].items():
                    self.report_error_text.insert(tk.END, f"{subject}：{count} 次错误\n")
            else:
                self.report_error_text.insert(tk.END, "当前还没有错题记录。\n")
            self.report_error_text.insert(
                tk.END,
                f"\n配置修改次数：{snapshot['settings_change_count']}\n",
            )

        self.report_event_list.delete(0, tk.END)
        for event in reversed(snapshot["event_log"]):
            self.report_event_list.insert(tk.END, f"[{event['timestamp']}] {event['category']} - {event['message']}")

    def _show_notifications(self) -> None:
        for title, message in self.controller.pop_notifications():
            messagebox.showinfo(title, message)

    def _heartbeat(self) -> None:
        now = time.monotonic()
        delta = now - self.last_tick
        self.last_tick = now
        self.controller.tick(delta)
        if now - self.last_save > 5:
            self.controller.save()
            self.last_save = now
        self.refresh_all()
        self.root.after(1000, self._heartbeat)

    def _ensure_lock_screen(self) -> None:
        if self.lock_window is not None and self.lock_window.winfo_exists():
            return
        self.lock_window = tk.Toplevel(self.root)
        self.lock_window.title("锁屏模式")
        self.lock_window.configure(bg="#143642")
        self.lock_window.attributes("-fullscreen", True)
        self.lock_window.attributes("-topmost", True)
        self.lock_window.protocol("WM_DELETE_WINDOW", lambda: None)
        self.lock_window.focus_force()

        main = tk.Frame(self.lock_window, bg="#143642")
        main.pack(fill="both", expand=True, padx=80, pady=60)

        tk.Label(
            main,
            text="休息一下，再继续前进",
            bg="#143642",
            fg="#f1faee",
            font=("Microsoft YaHei UI", 28, "bold"),
        ).pack(anchor="w")
        tk.Label(
            main,
            textvariable=self.lock_message_var,
            bg="#143642",
            fg="#f4a261",
            font=("Microsoft YaHei UI", 15),
            wraplength=900,
            justify="left",
        ).pack(anchor="w", pady=(18, 10))
        tk.Label(
            main,
            textvariable=self.lock_status_var,
            bg="#143642",
            fg="#d9ed92",
            font=("Microsoft YaHei UI", 13),
        ).pack(anchor="w")
        tk.Label(
            main,
            textvariable=self.rest_status_var,
            bg="#143642",
            fg="#a8dadc",
            font=("Microsoft YaHei UI", 13),
        ).pack(anchor="w", pady=(4, 20))

        action_bar = tk.Frame(main, bg="#143642")
        action_bar.pack(anchor="w", pady=(0, 20))
        ttk.Button(action_bar, text="开始休息倒计时", command=self._start_rest).pack(side="left", padx=(0, 10))
        ttk.Button(action_bar, text="生成解锁题", command=self._generate_quiz).pack(side="left", padx=10)
        subject_combo = ttk.Combobox(
            action_bar,
            textvariable=self.quiz_subject_var,
            width=10,
            state="readonly",
            values=self.controller.state["rules"]["enabled_subjects"],
        )
        subject_combo.pack(side="left", padx=10)
        difficulty_combo = ttk.Combobox(
            action_bar,
            textvariable=self.quiz_difficulty_var,
            width=10,
            state="readonly",
            values=list(DIFFICULTIES.keys()),
        )
        difficulty_combo.pack(side="left", padx=10)

        self.lock_question_frame = ttk.LabelFrame(main, text="知识解锁题", style="Section.TLabelframe")
        self.lock_question_frame.pack(fill="x", pady=(0, 20))
        tk.Label(
            self.lock_question_frame,
            textvariable=self.quiz_question_var,
            bg="#fffdf8",
            fg="#2b2d42",
            wraplength=1000,
            justify="left",
            font=("Microsoft YaHei UI", 13),
            padx=16,
            pady=16,
        ).pack(fill="x")

        options_container = ttk.Frame(self.lock_question_frame)
        options_container.pack(fill="x", padx=16, pady=(0, 12))
        self.lock_question_buttons = []
        for idx in range(4):
            btn = ttk.Radiobutton(
                options_container,
                text="",
                variable=self.quiz_answer_var,
                value=idx,
            )
            btn.pack(anchor="w", pady=4)
            self.lock_question_buttons.append(btn)

        ttk.Button(self.lock_question_frame, text="提交答案", command=self._submit_quiz_answer).pack(anchor="w", padx=16, pady=(0, 8))
        tk.Label(
            self.lock_question_frame,
            textvariable=self.quiz_hint_var,
            bg="#fffdf8",
            fg="#8d5524",
            wraplength=1000,
            justify="left",
            font=("Microsoft YaHei UI", 11),
            padx=16,
            pady=8,
        ).pack(fill="x")

        parent_frame = ttk.LabelFrame(main, text="家长解锁", style="Section.TLabelframe")
        parent_frame.pack(fill="x")
        row = ttk.Frame(parent_frame)
        row.pack(fill="x", padx=16, pady=16)
        ttk.Entry(row, textvariable=self.parent_unlock_password_var, show="*", width=20).pack(side="left", padx=(0, 10))
        ttk.Button(row, text="家长密码解锁", command=self._unlock_with_parent_password).pack(side="left")

    def _start_rest(self) -> None:
        ok, message = self.controller.start_rest()
        self.controller.save()
        self.refresh_all()
        if not ok:
            messagebox.showwarning("无法开始休息", message)

    def _generate_quiz(self) -> None:
        ok, message, question = self.controller.start_quiz(
            self.quiz_subject_var.get(),
            self.quiz_difficulty_var.get(),
        )
        self.controller.save()
        if not ok or question is None:
            messagebox.showwarning("无法生成题目", message)
            return
        self.quiz_answer_var.set(-1)
        self.quiz_question_var.set(question["prompt"])
        self.quiz_hint_var.set("")
        for idx, choice in enumerate(question["choices"]):
            self.lock_question_buttons[idx].configure(text=choice)
        self.refresh_all()

    def _submit_quiz_answer(self) -> None:
        result = self.controller.answer_quiz(self.quiz_answer_var.get())
        self.controller.save()
        self.refresh_all()
        if result.success:
            self.quiz_question_var.set("")
            self.quiz_hint_var.set("")
            messagebox.showinfo("解锁成功", f"{result.message}\n新增 {result.reward_minutes} 分钟可用时间。")
            return
        hint = f"\n提示：{result.hint}" if result.hint else ""
        self.quiz_hint_var.set(f"{result.message}{hint}")
        messagebox.showwarning("回答结果", f"{result.message}{hint}")

    def _unlock_with_parent_password(self) -> None:
        ok, message = self.controller.unlock_with_parent_password(self.parent_unlock_password_var.get())
        self.controller.save()
        self.refresh_all()
        if ok:
            self.parent_unlock_password_var.set("")
            messagebox.showinfo("解锁成功", message)
        else:
            messagebox.showwarning("解锁失败", message)

    def _refresh_lock_screen(self) -> None:
        runtime = self.controller.state["runtime"]
        if runtime["is_locked"]:
            self._ensure_lock_screen()
            enabled_subjects = self.controller.state["rules"]["enabled_subjects"]
            if self.quiz_subject_var.get() not in enabled_subjects:
                self.quiz_subject_var.set(enabled_subjects[0])
            self.lock_message_var.set(runtime["lock_message"])
            self.lock_status_var.set(
                f"当前学生：{self.controller.state['profile']['child_name']} | 学段：{self.controller.state['profile']['grade_band']}"
            )
            if self.controller.rest_remaining_seconds:
                self.rest_status_var.set(f"休息剩余：{self.controller.dashboard_snapshot()['rest_remaining']}")
            else:
                self.rest_status_var.set("可选择休息倒计时、知识解锁或家长解锁。")
            self.lock_window.deiconify()
            self.lock_window.lift()
            self.lock_window.focus_force()
        elif self.lock_window is not None and self.lock_window.winfo_exists():
            self.lock_window.withdraw()


def main() -> None:
    root = tk.Tk()
    ScreenManagerApp(root)
    root.mainloop()


def create_app_root() -> tuple[tk.Tk, ScreenManagerApp]:
    root = tk.Tk()
    app = ScreenManagerApp(root)
    return root, app
