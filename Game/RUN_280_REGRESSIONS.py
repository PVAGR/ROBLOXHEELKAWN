import unittest,sys
names=[f'test{i}' for i in range(252,269)]+['test253f','test254g','test255h','test257j','test258k','test259l','test259l_extra','test_debit255h','test274.Restoration','test275','test276','test277','test278','test279','test280']
print('Selected modules:', ' '.join(names),flush=True)
r=unittest.TextTestRunner(verbosity=1).run(unittest.defaultTestLoader.loadTestsFromNames(names));sys.exit(not r.wasSuccessful())
