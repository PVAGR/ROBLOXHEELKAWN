"""Run unmodified HK286 modules and actual isolated server operations with engine fixtures."""
from pathlib import Path
from portable import *
T=ROOT/'Tests'
world=W.read_text()
def extract(a,b):
 return adapt(world[world.index(a):world.index(b,world.index(a))])
modules=[('Memory',H/'WorkshopMemory.luau'),('Approach',H/'CloseApproach.luau'),('Book',H/'VillageBook.luau'),('P',C/'InterfacePolicy.luau')]
src=(T/'engine.lua').read_text()+'\n'
for name,path in modules:src+='local '+name+'=(function()\n'+adapt(path.read_text())+'\nend)()\n'
src+='local Survival={}\n'
src+=extract('function Survival.timberOption','function Survival.forestryPlan')
src+=extract('function Survival.commitDelivery','function Survival.collectProjectMaterials')
src+=extract('function Survival.journeyStep','-- Artifact records travel')
src+='\n'+(T/'cases.lua').read_text()
run(src)
