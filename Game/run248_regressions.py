import unittest
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent/'vendor'))
names=['test247.Feedback.'+n for n in ('test_significant_advice_exact_and_ledger','test_routine_observation_is_original_and_archived','test_invalid_topic_retry_not_fabrication','test_legacy_letter_remains_unclassified','test_meeting_does_not_accept_advice_envelope','test_pass_does_not_become_observation')]+['test247.Board.'+n for n in ('test_issue_group_latest_and_all_reports_exact','test_issue_group_pagination_legacy_meeting','test_routine_reports_do_not_spam_main_board','test_bounded_report_cadence_and_changed_evidence')]+['test243.Inference.test_real_ws_242_compatibility_and_letter','test243.Inference.test_preflight_pin']+['test243.World.'+n for n in ('test_accelerated_advice_still_legal','test_accelerated_advice_wrong_weather_rejected','test_expired_advice_rejected')]
result=unittest.TextTestRunner(verbosity=2).run(unittest.defaultTestLoader.loadTestsFromNames(names));sys.exit(not result.wasSuccessful())
