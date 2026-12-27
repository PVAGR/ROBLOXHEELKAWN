-- Optional read-only Studio server command bar probe. Does not create letters.
local ws=game:GetService('Workspace')
print('Build status',ws:GetAttribute('HeelKawnStartup'),ws:GetAttribute('HeelKawnStartupError'),'completed tick',ws:GetAttribute('HeelKawnCompletedTick'))
print('Board disabled',ws:GetAttribute('HeelKawnCreatorBoardDisabled'),'HTTP enabled',game:GetService('HttpService').HttpEnabled)
print('Solo Studio',game:GetService('RunService'):IsStudio(),#game:GetService('Players'):GetPlayers())
print('Read board status through the Creator\'s Board interface; no synthetic correspondence inserted.')
