"""Compatibility alias for the current local launcher. No recovery-only CPU supervisor."""
import launch_heelkawn as launch
if __name__ == '__main__':
    try: launch.main()
    except KeyboardInterrupt: print('Bridge stopped.', flush=True)
    except Exception as exc:
        print('STARTUP FAILED:', launch.b.safe_error(exc), flush=True)
        raise SystemExit(1)
