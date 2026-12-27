-- Paste into the Studio SERVER command bar during solo Play. Read-only; no letters generated.
local h=game:GetService('HttpService')
print('HK241 HTTP enabled:',h.HttpEnabled)
print('HK241 most recent inference transport:',workspace:GetAttribute('HeelKawnGenesisConnection'))
for _,host in ipairs({'127.0.0.1','localhost'}) do
 local ok,res=pcall(function()return h:RequestAsync({Url='http://'..host..':8766/health',Method='GET'})end)
 if ok then print('HK241 bridge',host,res.StatusCode,res.Body) else warn('HK241 bridge',host,tostring(res)) end
end
print('HK241 board mounted:',workspace:GetAttribute('HeelKawnCreatorBoardFoundingReady'))
