"""Validate evidence from the isolated UE4SS runs. Never launch the game."""
from pathlib import Path
import sys
import re

base=Path(sys.argv[1]) if len(sys.argv)>1 else Path('.work/qa')
def read(label):
    return (base/(label+'.log')).read_text('utf8')
def rows(label,kind):
    return [s.split() for s in re.findall(r'\[TeaQA\] '+kind+r' (.+)',read(label))]
def samples(label):
    result=[]
    for args,delta in zip(rows(label,'prepare'),rows(label,'delta'),strict=True):
        assert args[2]=='12345'
        result.append((tuple(map(float,args[:2])),int(args[3]),list(map(float,delta))))
    assert len(result)==2
    return result
baseline=samples('vanilla')
assert samples('three')==baseline
for i,((low,high),hard,stats) in enumerate(baseline):
    assert hard==(0,5)[i] and stats[0]==(569,585)[i]
    (lo,hi),mode,half=samples('four')[i]
    assert mode==hard and max(abs(low-2*lo),abs(high-2*hi))<1e-7
    assert half[0]==stats[0] and abs(half[3]*2-stats[3])<1/255
    (lo,hi),mode,kept=samples('five')[i]
    assert mode==hard and lo==hi==0 and kept==[stats[0],0,0,0,stats[0],0]
print('OK three damage curves and baseline, two modes, 1154 retained voxels')
assert rows('clean','delta')[0][-1]=='475'
assert ['1.5','Material_Crystal','712'] in rows('clean','yield')
assert [int(row[2]) for row in rows('reload','yield')]==[4184,4881,5578,6973]
for maximum in (60000,90000,120000):
    moves=[row for row in rows('paid','move') if float(row[3])==maximum]
    assert any(row[2]=='0' and row[4]=='true' and float(row[5])==maximum for row in moves)
    assert any(row[2]=='1' and row[4]=='false' for row in moves)
print('OK hardness 9 conversion, material yield and three capacity limits')
costs=[list(map(float,row)) for row in rows('paid101','deduct')]
assert costs==[
    [9000,-120,10000,2000,200,0,0,0],[18000,-120,15000,3000,500,0,0,0],
    [7200,-120,0,1500,200,0,0,0],[13500,-120,0,0,350,150,80,0],
    [12000,-120,0,0,300,200,0,80],
    [30000,-120,0,0,600,0,300,200]]
assert 'repeat false' in read('paid101')
assert 'levels 5/5/5' in read('five') and 'reset 5/5/5 -> 3/2/3' in read('english')
assert 'reset 2/1/4 -> 2/1/3' in read('clean')
assert 'bc 3 2 3 0 60000.0' in read('removed') and 'HouseUpgradeUnit_粉碎机' in read('removed')
assert 'migrated yield 5 -> 4' in read('paid101')
assert 'icons 5 4 5' in read('paid101')
assert 'levels 3/4/3' in read('reload101') and 'migrated yield' not in read('reload101')
for level,rate in [(3,1.2),(4,1.5)]:
    assert any(int(row[1])==level and abs(float(row[5])-rate)<1e-6 for row in rows('paid101','bc'))
print('OK six upgrades, level limits, 120% and 150%, save migration and reload')
