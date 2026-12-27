# HK310 changes (on HK309)

67 changes. Fewer than the 100 asked for; nothing is split or padded to raise the count.
Not yet played in Roblox Studio or with live Qwen.

## Horses
1. A rider's horse is no longer deleted and rebuilt when the next waypoint is close (the in-and-out bug).
2. Residents mount only for journeys over 45 studs, judged by the destination.
3. Riders wait a few seconds at a stop before dismounting.
4. Mounting needs the horse beside you.
5. A dismounted horse stays where you left it and steps aside.
6. A called horse walks to you.
7. Your horse follows when you wander off.
8. "Wait here" and "Follow me".
9. Walk, trot and gallop by distance, with gradual speed-up.
10. Smooth turning.
11. Steers around walls and fences.
12. Stops at water and cliffs.
13. Crosses solid bridges.
14. Tells you when it cannot find a way across.
15. Waits at a cave entrance and tells you.
16. Stays behind if you are suddenly relocated.
17. A council summons no longer deletes your horse.
18. Council horses walk home instead of snapping there.
19. Council horses walk to the rider before anyone mounts.
20. A herd of three wild horses beside each village.
21. Wild horses wander.
22. Idle horses lower their heads to graze.
23. Legs step in time with speed.
24. Tails move.
25. Taming takes three berry offerings with a pause between (was instant).
26. Trust shows over the horse's head.
27. Every horse has a name.
28. Owned horses show their keeper.
29. One horse per keeper; others cannot take it.
30. Walk-up prompts: L (offer, ride, dismount) and P (wait, follow).
31. Gamepad X and Y for the same.
32. Saddle appears only once tamed.
33. Five coat colours.
34. Residents befriend a horse by standing beside it with berries.
35. Position, keeper and trust are saved.
36. Horses owned in an older save are carried over.
37. A horse whose keeper is gone returns to the wild.
38. New foals arrive only when no player is near.
39. On-screen messages for each horse action.

## Camp hounds (new animal)
40. Two wild hounds beside each village.
41. Tamed with three offerings of food.
42. Follows its keeper.
43. Can be told to wait.
44. Growls and shows a warning when a wolf is within 40 studs.
45. "Find berries" leads you to a ripe bush.
46. A kept hound wags faster.
47. Named and saved like a horse.

## Council talk and letters
48. Varied openings.
49. Residents use each other's first names.
50. Plain agreement and disagreement.
51. Problems described in everyday words.
52. A plan is said once; others add their voice.
53. Recent work told as a sentence.
54. A visitor mentions their home village once, not every turn.
55. The "measured tutor choice" sentence is gone.
56. Richard's report is written as a letter.
57. It says how many agreed and who did not.
58. The follow-up test is in plain words.
59. No tick number in the letter heading.
60. Attendance without stud distances.
61. "Agreed focus" replaces the MANDATE / FIELD TEST block.
62. Ledger codes appear only under Show evidence.
63. Reply hashes removed from the minutes.
64. Report headings drop "related retained reports".
65. Preference codes hidden unless evidence is shown.

## Other fixes
66. Settlement markers now get their label.
67. Goblins no longer pause between steps.

## Test changes
TEST_RETURN_301.py expected instant two-berry taming and riding into a cave. It now
expects three offerings and a horse that waits above ground.
