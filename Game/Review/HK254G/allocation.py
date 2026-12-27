"""Host-side reference, NOT a live Roblox inventory. Single-threaded, non-yielding calls.
All mutations below are a fixture for the host's authoritative inventory transaction.
No chest memory, inference, transport or ACK can create stock or authorize spending.
"""
from copy import deepcopy
from project_reasoning import qmap, name, quantity
from Review.HK250E.stage2_ledger import scope as validate_scope, tick as valid_tick


def require(ok, why):
    if not ok: raise ValueError(why)


def positive(m):
    return {k:v for k,v in qmap(m).items() if v}

class Allocation:
    """One actor/body/control/run; explicit voluntary partial holds, not forced tasks.
    Whole carried map is authoritative in this fixture (omitted item = zero).
    Version is a CAS on ALL stock/hold changes. Reconstruct with fresh stock after restart;
    no old allocation/debit replay. Host must serialize all relevant mutation paths.
    """
    def __init__(self, scope, stock, now=0):
        validate_scope(scope); require(valid_tick(now),'tick')
        self.scope=deepcopy(scope); self.stock=positive(stock); self.now=now
        self.revision=0; self.holds={}; self.paid={}
    def _check(self, scope, revision, now):
        require(scope==self.scope and type(revision) is int and revision==self.revision,'stale scope/revision')
        require(valid_tick(now) and now>=self.now,'time regression')
        require(not any(h['expires']<=now for h in self.holds.values()),'refresh expired holds before mutation')
    def _expire(self, now):
        self.now=now
        self.holds={k:v for k,v in self.holds.items() if v['expires']>now}
    def _available(self, excluding=None):
        result=dict(self.stock)
        for k,h in self.holds.items():
            if k!=excluding:
                for item,n in h['held'].items():result[item]=result.get(item,0)-n
        require(all(v>=0 for v in result.values()),'allocation invariant')
        return result
    def snapshot(self, scope, now):
        require(scope==self.scope and valid_tick(now) and now>=self.now,'scope/time')
        prior=len(self.holds); self._expire(now)
        if len(self.holds)!=prior:self.revision+=1
        return deepcopy({'scope':self.scope,'tick':now,'revision':self.revision,'carried':self.stock,'unallocated':self._available(),'holds':self.holds})
    def reserve(self, scope, revision, now, project, cost, requested, expires, *, voluntary=False):
        self._check(scope,revision,now)
        require(voluntary is True and name(project) and valid_tick(expires) and now<expires<=now+2400,'voluntary hold/expiry')
        cost=positive(cost); requested=positive(requested)
        require(cost and all(n<=cost.get(k,0) for k,n in requested.items()),'hold exceeds cost')
        free=self._available(project)
        # Atomic full requested hold or none; partial funding is explicitly requested.
        require(all(n<=free.get(k,0) for k,n in requested.items()),'competing allocation')
        self.now=now;self.holds[project]={'cost':cost,'held':requested,'expires':expires};self.revision+=1
        return self.snapshot(scope,now)
    def release(self, scope, revision, now, project, *, voluntary=False):
        self._check(scope,revision,now);require(voluntary is True,'release not authorized')
        self._expire(now);self.holds.pop(project,None);self.revision+=1
    def acquire(self, scope, revision, now, actual_stock):
        """Reconcile AFTER a trusted acquisition. Replaces observed inventory, not a transfer API.
        If stock has fallen below any holds, drop all holds, never fabricate or reassign stock.
        """
        self._check(scope,revision,now); stock=positive(actual_stock);self._expire(now);self.stock=stock
        try:self._available()
        except ValueError:self.holds.clear()
        self.revision+=1
    def pay(self, scope, revision, now, project, payment, target, incarnation, cost):
        """Reference atomic commit of new component payment only. Real host must couple
        debit to placement commit/rollback. Never call from a bridge retry or ACK.
        """
        self._check(scope,revision,now); require(all(name(v) for v in (project,payment,target,incarnation)),'payment binding')
        cost=positive(cost);require(cost,'empty debit')
        require(payment not in self.paid and not any((r['target'],r['incarnation'])==(target,incarnation) for r in self.paid.values()),'already paid')
        h=self.holds.get(project);require(h is not None and h['cost']==cost,'missing or changed commitment')
        free=self._available(project);require(all(free.get(k,0)>=n and h['held'].get(k,0)==n for k,n in cost.items()),'unfunded payment')
        self.now=now;before=dict(self.stock)
        for k,n in cost.items():self.stock[k]-=n
        self.holds.pop(project);self.revision+=1
        record={'project':project,'payment':payment,'target':target,'incarnation':incarnation,'cost':cost,'before':before,'after':dict(self.stock),'tick':now}
        self.paid[payment]=deepcopy(record);return record
    def other_debit(self, scope, revision, now, cost, *, urgent_authorized=False):
        """Every non-project debit must check holds. Explicit emergency override releases
        all holds if necessary; never consumes unavailable stock. No automatic priority.
        """
        self._check(scope,revision,now);cost=positive(cost);require(cost,'empty debit')
        require(all(self.stock.get(k,0)>=n for k,n in cost.items()),'insufficient actual stock')
        free=self._available()
        if any(free.get(k,0)<n for k,n in cost.items()):
            require(urgent_authorized is True,'reserved stock');self.holds.clear()
        self.now=now
        for k,n in cost.items():self.stock[k]-=n
        self.revision+=1
