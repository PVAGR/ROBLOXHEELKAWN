-- Local solo Studio server Command Bar; no resident letter or task is created.
local http=game:GetService('HttpService')
print('HEELKAWN 242',game:GetService('Workspace'):GetAttribute('HeelKawnGenesisConnection'),'HttpEnabled',http.HttpEnabled)
local ok,ws=pcall(function()return http:CreateWebStreamClient(Enum.WebStreamClientType.WebSocket,{Url='ws://localhost:8767'})end)
if not ok then warn('WS open:',ws);return end
local done=false
local function stop() if done then return end;done=true;pcall(function()ws:Close()end)end
ws.Error:Connect(function(code,msg)warn('WS error',code,msg);stop()end)
ws.MessageReceived:Connect(function(raw)print('WS HELLO',raw);stop()end)
task.spawn(function()
 local deadline=os.clock()+8
 while not done and ws.ConnectionState~=Enum.WebStreamClientState.Open and os.clock()<deadline do task.wait(.1)end
 if done then return end
 if ws.ConnectionState~=Enum.WebStreamClientState.Open then warn('WS opening deadline');stop();return end
 ws:Send(http:JSONEncode({id='diagnostic',path='hello',data={}}));task.wait(10);if not done then warn('WS reply deadline');stop()end
end)
