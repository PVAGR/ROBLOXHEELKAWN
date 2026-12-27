# HK355 permanent project consolidation

Inputs: complete HK354 archive plus creator-supplied HK355 place, manifest, packaging/rebuild scripts, and root documentation. The uploaded HK355 manifest still labels correspondence 347. This is a compatibility identifier, not a verified revision counter.

- HK354 ZIP CRC and 895/895 runtime hashes passed.
- Reconstructed HK355 before edits: 895/895 runtime hashes and 80/80 embedded source hashes passed.
- Compared the actual embedded HK354/HK355 scripts: HeelKawnWorld, GreatRange, HeelKawnPlayerUI changed.
- Repaired two camera nil guards only; both embedded and editable source updated. Other 79 scripts and all non-script XML bytes remained unchanged from uploaded HK355. Updated canonical place, source and stable launcher hashes.
- After repair: all 895 listed runtime hashes passed, all 80 embedded scripts match the source mirror (normalized line endings) and source manifest.
- Removed stale candidate lock from the distributed archive; no game file or save deletion.
- Consolidated root documentation and superseded automatic ZIP workflow.
- Native Roblox Studio, live launcher, Ollama, gameplay, and actual Windows save continuity were not tested in this Linux environment. No local Windows files were accessed.
- Existing Git history and other potentially newer unuploaded local files are not available here. Retain the old local folder until you confirm the permanent folder launches.

## Exact camera change

```diff
--- HK355 original
+++ HK355 consolidated
@@ -1970,6 +1970,6 @@
   -- HK355: also load on ARRIVAL and every few seconds while parked, so an observer who "flies to"
   -- a distant island sees it stream in without nudging the camera (the old check only fired on >140-stud movement).
-  local arrived=(pos-streamPos or Vector3.one*1e9).Magnitude>140
-  local parkedRefresh=streamAt>-1e8 and os.clock()-streamAt>3 and (pos-streamPos).Magnitude<140
+  local arrived=not streamPos or (pos-streamPos).Magnitude>140
+  local parkedRefresh=streamPos~=nil and streamAt>-1e8 and os.clock()-streamAt>3 and (pos-streamPos).Magnitude<140
   if not streamBusy and os.clock()-streamAt>1.5 and (arrived or parkedRefresh or not streamPos) then
    streamBusy=true; streamAt=os.clock(); streamPos=pos
```
