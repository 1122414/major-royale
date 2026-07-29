"""模因远征外测门禁统计测试。"""

from tools.analyze_extraction_playtests import analyze_summaries


def test_playtest_gate_accepts_target_cohort():
    summaries = []
    for tester_index in range(10):
        for run_index in range(5):
            summaries.append(
                {
                    "run_id": f"T{tester_index:02d}-{run_index}",
                    "tester_id": f"T{tester_index:02d}",
                    "started_at_unix": tester_index * 10000 + run_index * 2000,
                    "difficulty": 0,
                    "duration_seconds": 1800 + (run_index - 2) * 60,
                    "tutorial_completed": tester_index < 8,
                    "attempted_extraction": run_index > 0 or tester_index < 7,
                    "outcome": (
                        "extracted"
                        if run_index > 0 or tester_index < 4
                        else "failed"
                    ),
                    "extraction_revealed": True,
                    "moved_after_extraction_reveal": (tester_index + run_index) % 2 == 0,
                }
            )
    result = analyze_summaries(summaries)
    assert result["all_gates_passed"]
    assert result["summary_count"] == 50
    assert result["tester_count"] == 10


def test_playtest_gate_rejects_missing_real_cohort():
    result = analyze_summaries([])
    assert not result["all_gates_passed"]
    assert not any(result["gates"].values())


def test_unlabeled_internal_runs_do_not_count_toward_external_gate():
    summaries = [
        {
            "run_id": f"internal-{index}",
            "tester_id": "",
            "outcome": "extracted",
            "difficulty": 0,
            "duration_seconds": 30 * 60,
        }
        for index in range(50)
    ]
    result = analyze_summaries(summaries)
    assert result["summary_count"] == 0
    assert result["unlabeled_summary_count"] == 50
    assert not result["gates"]["total_runs"]
