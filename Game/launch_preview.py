"""Explicit opt-in for the existing local Qwen bridge. No download or OS changes."""
import sys
import launch_heelkawn as launch

def main(args):
    if args != ['--with-qwen']:
        print('Use START_HEELKAWN.bat for the unified Qwen preview.')
        return 2
    print('Experimental Studio preview; graphics stability is not qualified. Existing Qwen3.5:9b, 12 GPU layers. Stop on display corruption or device reset.',flush=True)
    try:
        launch.main()
    except KeyboardInterrupt:
        print('Bridge stopped.',flush=True)
    except Exception as e:
        print('STARTUP FAILED:',launch.b.safe_error(e),flush=True)
        return 1
    return 0
if __name__=='__main__':sys.exit(main(sys.argv[1:]))
