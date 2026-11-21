extends Node2D

const Art := preload("res://scripts/art.gd")
const EnvironmentBuilding := preload("res://scripts/environment_building.gd")
const EnvironmentTree := preload("res://scripts/environment_tree.gd")
const EnvironmentProp := preload("res://scripts/environment_prop.gd")
const GRASS := preload("res://assets/art/slice-grass-25d-v1.png")
const PATH := preload("res://assets/art/slice-path-25d-v1.png")
const GroundCover := preload("res://scripts/ground_cover.gd")
const YardAtmosphere := preload("res://scripts/yard_atmosphere.gd")
const ThreatEntity := preload("res://scripts/threat_entity.gd")
const TowerRift := preload("res://scripts/tower_rift.gd")
const SHARD_ICON := preload("res://assets/art/stage1/icons/relic-copper-shard.png")
# Base yard, round 2: one painted ground plate (unmodulated albedo, 2 px per world px) replaces the procedural
# ground, trails and tufts inside YARD_RECT; dressing below is decorative unless listed with a foot collision.
const YARD_DIR := "res://assets/art/yard-v2/"
const YARD_GROUND := preload("res://assets/art/yard-v2/ground-v2.png")
const YARD_RECT := Rect2(0, 450, 1800, 1350)
# Old tree feet re-dressed in place: [image, foot pivot in image px, trunk radius (sapling is slimmer)].
const YARD_TREES := {Vector2(90, 1060): ["tree-slender", Vector2(86, 392), 14.0], Vector2(228, 1106): ["tree-broadleaf", Vector2(102, 225), 14.0], Vector2(280, 1160): ["tree-halfdead", Vector2(95, 294), 14.0], Vector2(150, 1220): ["tree-sapling", Vector2(48, 160), 6.0]}
# [image, foot point, foot pivot in image px, depth line (-1 = foot; 941 = house wall attachments)].
# The shrub pair and fern beside B's east stake sit ~25 px east of the plan so both survey stakes stay visible.
const YARD_PROPS := [["log-pile", Vector2(378, 957), Vector2(48.0, 54), -1], ["chopping-stump", Vector2(360, 954), Vector2(37.5, 47), -1], ["raincoat", Vector2(392, 932), Vector2(32.0, 107), 941], ["boots", Vector2(414, 947), Vector2(24.0, 34), -1], ["lantern", Vector2(362, 919), Vector2(16.0, 52), 941], ["toolbox", Vector2(314, 1025), Vector2(50.0, 46), -1], ["toolbox", Vector2(1170, 960), Vector2(50.0, 46), -1], ["cable-reel", Vector2(335, 1007), Vector2(25.0, 67), -1], ["cable-reel", Vector2(1109, 951), Vector2(25.0, 67), -1], ["pole-bundle", Vector2(308, 1000), Vector2(13.0, 104), -1], ["pole-bundle", Vector2(1171, 938), Vector2(13.0, 104), -1], ["work-mat", Vector2(363, 1018), Vector2(67.5, 42), -1], ["work-mat", Vector2(1155, 973), Vector2(67.5, 42), -1], ["lamp-post", Vector2(716, 986), Vector2(63.0, 203), -1], ["lamp-post", Vector2(1120, 1052), Vector2(63.0, 203), -1], ["mile-stake", Vector2(730, 1007), Vector2(17.0, 53), -1], ["mile-stake", Vector2(927, 1027), Vector2(17.0, 53), -1], ["road-stones", Vector2(697, 1008), Vector2(40.5, 46), -1], ["road-stones", Vector2(920, 1031), Vector2(40.5, 46), -1], ["road-stones", Vector2(1037, 1061), Vector2(40.5, 46), -1], ["fence-segment", Vector2(120, 858), Vector2(107.5, 78), -1], ["fence-segment", Vector2(205, 850), Vector2(107.5, 78), -1], ["fence-segment", Vector2(754, 973), Vector2(107.5, 78), -1], ["fence-segment", Vector2(1030, 1107), Vector2(107.5, 78), -1], ["fence-segment", Vector2(1324, 1044), Vector2(107.5, 78), -1], ["wall-segment", Vector2(232, 875), Vector2(70.0, 66), -1], ["wall-segment", Vector2(791, 978), Vector2(70.0, 66), -1], ["wall-segment", Vector2(1110, 1143), Vector2(70.0, 66), -1], ["wall-segment", Vector2(1377, 1060), Vector2(70.0, 66), -1], ["fallen-log", Vector2(327, 1208), Vector2(66.5, 68), -1], ["fallen-log", Vector2(1342, 1137), Vector2(66.5, 68), -1], ["forest-stump", Vector2(382, 1185), Vector2(57.0, 71), -1], ["forest-stump", Vector2(1330, 1194), Vector2(57.0, 71), -1], ["mushrooms", Vector2(360, 1205), Vector2(20.5, 34), -1], ["mushrooms", Vector2(1349, 1203), Vector2(20.5, 34), -1], ["mushrooms", Vector2(771, 1119), Vector2(20.5, 34), -1], ["tree-broadleaf", Vector2(1410, 940), Vector2(102.0, 225), -1], ["tree-sapling", Vector2(1314, 1158), Vector2(48.0, 160), -1], ["shrub-a", Vector2(132, 864), Vector2(53.0, 70), -1], ["shrub-a", Vector2(218, 862), Vector2(53.0, 70), -1], ["shrub-a", Vector2(216, 972), Vector2(53.0, 70), -1], ["shrub-a", Vector2(222, 1094), Vector2(53.0, 70), -1], ["shrub-a", Vector2(293, 1191), Vector2(53.0, 70), -1], ["shrub-a", Vector2(838, 1091), Vector2(53.0, 70), -1], ["shrub-a", Vector2(1073, 1161), Vector2(53.0, 70), -1], ["shrub-a", Vector2(1368, 1103), Vector2(53.0, 70), -1], ["shrub-b", Vector2(108, 871), Vector2(45.0, 62), -1], ["shrub-b", Vector2(259, 1100), Vector2(45.0, 62), -1], ["shrub-b", Vector2(310, 1177), Vector2(45.0, 62), -1], ["shrub-b", Vector2(393, 1196), Vector2(45.0, 62), -1], ["shrub-b", Vector2(822, 1105), Vector2(45.0, 62), -1], ["shrub-b", Vector2(1099, 1185), Vector2(45.0, 62), -1], ["shrub-b", Vector2(1338, 1115), Vector2(45.0, 62), -1], ["fern-a", Vector2(100, 878), Vector2(46.0, 56), -1], ["fern-a", Vector2(183, 870), Vector2(46.0, 56), -1], ["fern-a", Vector2(238, 984), Vector2(46.0, 56), -1], ["fern-a", Vector2(210, 1103), Vector2(46.0, 56), -1], ["fern-a", Vector2(268, 1196), Vector2(46.0, 56), -1], ["fern-a", Vector2(371, 1220), Vector2(46.0, 56), -1], ["fern-a", Vector2(808, 1123), Vector2(46.0, 56), -1], ["fern-a", Vector2(1077, 1142), Vector2(46.0, 56), -1], ["fern-a", Vector2(1316, 1103), Vector2(46.0, 56), -1], ["fern-b", Vector2(244, 885), Vector2(33.5, 50), -1], ["fern-b", Vector2(258, 986), Vector2(33.5, 50), -1], ["fern-b", Vector2(245, 1128), Vector2(33.5, 50), -1], ["fern-b", Vector2(311, 1197), Vector2(33.5, 50), -1], ["fern-b", Vector2(799, 1135), Vector2(33.5, 50), -1], ["fern-b", Vector2(1093, 1136), Vector2(33.5, 50), -1], ["fern-b", Vector2(1329, 1095), Vector2(33.5, 50), -1], ["grass-a", Vector2(145, 873), Vector2(36.0, 80), -1], ["grass-a", Vector2(196, 861), Vector2(36.0, 80), -1], ["grass-a", Vector2(230, 1004), Vector2(36.0, 80), -1], ["grass-a", Vector2(214, 1127), Vector2(36.0, 80), -1], ["grass-a", Vector2(278, 1206), Vector2(36.0, 80), -1], ["grass-a", Vector2(749, 1125), Vector2(36.0, 80), -1], ["grass-a", Vector2(1056, 1139), Vector2(36.0, 80), -1], ["grass-a", Vector2(1276, 1085), Vector2(36.0, 80), -1], ["grass-b", Vector2(160, 858), Vector2(40.5, 44), -1], ["grass-b", Vector2(248, 1012), Vector2(40.5, 44), -1], ["grass-b", Vector2(237, 1115), Vector2(40.5, 44), -1], ["grass-b", Vector2(330, 1210), Vector2(40.5, 44), -1], ["grass-b", Vector2(771, 1143), Vector2(40.5, 44), -1], ["grass-b", Vector2(1044, 1156), Vector2(40.5, 44), -1], ["grass-b", Vector2(1299, 1108), Vector2(40.5, 44), -1]]
# Large pieces that get a small foot collision so nobody walks through them: [image, foot, pivot, local foot rect].
const YARD_SOLIDS := [["rain-barrel", Vector2(330, 938), Vector2(34, 88), Rect2(-13, -9, 26, 12)], ["tarp-crate", Vector2(284, 1009), Vector2(73, 92), Rect2(-24, -10, 48, 14)], ["tarp-crate", Vector2(1145, 936), Vector2(73, 92), Rect2(-24, -10, 48, 14)]]
# Rest of the district (artifacts/district-rest-art-2026-11-20): north / east ground bands, the old courtyard's
# masonry walls (looks only; WALLS collisions unchanged) and 75 decorative pieces without collision.
const LIFT := Color(1.12, 1.12, 1.12)
const REST_NORTH := preload("res://assets/art/district-rest/district-north-ground.png")
const REST_EAST := preload("res://assets/art/district-rest/district-east-ground.png")
# [wall rect, image, foot pivot px, depth line]; horizontal walls sort on their foot, the two long side walls on
# their top segment so they stay behind whatever stands in the courtyard.
const REST_WALLS := [[Rect2(1750, 1190, 470, 24), "courtyard-wall-h", Vector2(4, 84), 1214.0], [Rect2(2300, 1190, 100, 24), "courtyard-wall-h-100", Vector2(4, 84), 1214.0], [Rect2(1750, 1660, 650, 24), "courtyard-wall-h-650", Vector2(4, 84), 1684.0], [Rect2(1750, 1190, 24, 494), "courtyard-wall-v", Vector2(4, 92), 1214.0], [Rect2(2376, 1190, 24, 494), "courtyard-wall-v", Vector2(4, 92), 1214.0]]
const REST_DECOR := [["res://assets/art/district-rest/pipe-stack.png", Vector2(1805, 1350), Vector2(25.77, 75)], ["res://assets/art/district-rest/instrument-case.png", Vector2(2165, 1270), Vector2(51.82, 66)], ["res://assets/art/district-rest/notice-frame.png", Vector2(2325, 540), Vector2(45.34, 77)], ["res://assets/art/district-rest/signal-pole.png", Vector2(2020, 455), Vector2(20.5, 165)], ["res://assets/art/district-rest/vine-plinth.png", Vector2(1795, 1250), Vector2(49.67, 83)], ["res://assets/art/district-rest/vine-plinth.png", Vector2(2360, 1290), Vector2(49.67, 83)], ["res://assets/art/yard-v2/fern-a.png", Vector2(1240, 380), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(1255, 394), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(1520, 150), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(1535, 162), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(1785, 770), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(1905, 878), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(1920, 890), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(2470, 875), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(2482, 890), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(2455, 1150), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(2505, 1350), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(1810, 1715), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-a.png", Vector2(1910, 1725), Vector2(46.0, 56)], ["res://assets/art/yard-v2/fern-b.png", Vector2(1220, 395), Vector2(33.5, 50)], ["res://assets/art/yard-v2/fern-b.png", Vector2(1505, 165), Vector2(33.5, 50)], ["res://assets/art/yard-v2/fern-b.png", Vector2(1802, 790), Vector2(33.5, 50)], ["res://assets/art/yard-v2/fern-b.png", Vector2(1935, 882), Vector2(33.5, 50)], ["res://assets/art/yard-v2/fern-b.png", Vector2(2460, 895), Vector2(33.5, 50)], ["res://assets/art/yard-v2/fern-b.png", Vector2(2470, 1135), Vector2(33.5, 50)], ["res://assets/art/yard-v2/fern-b.png", Vector2(2490, 1360), Vector2(33.5, 50)], ["res://assets/art/yard-v2/fern-b.png", Vector2(1825, 1725), Vector2(33.5, 50)], ["res://assets/art/yard-v2/shrub-a.png", Vector2(1250, 395), Vector2(53.0, 70)], ["res://assets/art/yard-v2/shrub-a.png", Vector2(1545, 175), Vector2(53.0, 70)], ["res://assets/art/yard-v2/shrub-a.png", Vector2(1805, 790), Vector2(53.0, 70)], ["res://assets/art/yard-v2/shrub-a.png", Vector2(1930, 900), Vector2(53.0, 70)], ["res://assets/art/yard-v2/shrub-a.png", Vector2(2475, 920), Vector2(53.0, 70)], ["res://assets/art/yard-v2/shrub-a.png", Vector2(2495, 1355), Vector2(53.0, 70)], ["res://assets/art/yard-v2/shrub-a.png", Vector2(1800, 1730), Vector2(53.0, 70)], ["res://assets/art/yard-v2/shrub-b.png", Vector2(1160, 350), Vector2(45.0, 62)], ["res://assets/art/yard-v2/shrub-b.png", Vector2(1415, 140), Vector2(45.0, 62)], ["res://assets/art/yard-v2/shrub-b.png", Vector2(2505, 910), Vector2(45.0, 62)], ["res://assets/art/yard-v2/shrub-b.png", Vector2(2510, 1530), Vector2(45.0, 62)], ["res://assets/art/yard-v2/shrub-b.png", Vector2(1930, 1740), Vector2(45.0, 62)], ["res://assets/art/yard-v2/grass-a.png", Vector2(1100, 330), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(1400, 120), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(1815, 790), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(1960, 905), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(2460, 910), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(2495, 1365), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-a.png", Vector2(1810, 1740), Vector2(36.0, 80)], ["res://assets/art/yard-v2/grass-b.png", Vector2(1150, 345), Vector2(40.5, 44)], ["res://assets/art/yard-v2/grass-b.png", Vector2(1430, 155), Vector2(40.5, 44)], ["res://assets/art/yard-v2/grass-b.png", Vector2(1910, 910), Vector2(40.5, 44)], ["res://assets/art/yard-v2/grass-b.png", Vector2(2490, 945), Vector2(40.5, 44)], ["res://assets/art/yard-v2/grass-b.png", Vector2(2480, 1510), Vector2(40.5, 44)], ["res://assets/art/yard-v2/grass-b.png", Vector2(1890, 1730), Vector2(40.5, 44)], ["res://assets/art/yard-v2/fence-segment.png", Vector2(1470, 140), Vector2(107.5, 78)], ["res://assets/art/yard-v2/fence-segment.png", Vector2(2535, 1020), Vector2(107.5, 78)], ["res://assets/art/yard-v2/forest-stump.png", Vector2(1160, 380), Vector2(57.0, 71)], ["res://assets/art/yard-v2/forest-stump.png", Vector2(2520, 1450), Vector2(57.0, 71)], ["res://assets/art/yard-v2/road-stones.png", Vector2(2040, 300), Vector2(40.5, 46)], ["res://assets/art/yard-v2/road-stones.png", Vector2(2270, 730), Vector2(40.5, 46)], ["res://assets/art/yard-v2/road-stones.png", Vector2(2465, 1040), Vector2(40.5, 46)], ["res://assets/art/yard-v2/road-stones.png", Vector2(2425, 1695), Vector2(40.5, 46)], ["res://assets/art/yard-v2/cable-reel.png", Vector2(2180, 1280), Vector2(25.0, 67)], ["res://assets/art/yard-v2/cable-reel.png", Vector2(1900, 520), Vector2(25.0, 67)], ["res://assets/art/yard-v2/toolbox.png", Vector2(1925, 522), Vector2(50.0, 46)], ["res://assets/art/yard-v2/tarp-crate.png", Vector2(1845, 540), Vector2(73.0, 92)], ["res://assets/art/yard-v2/wall-segment.png", Vector2(1190, 350), Vector2(70.0, 66)], ["res://assets/art/yard-v2/tree-slender.png", Vector2(65, 260), Vector2(86.0, 392)], ["res://assets/art/yard-v2/tree-halfdead.png", Vector2(75, 455), Vector2(95.0, 294)], ["res://assets/art/yard-v2/tree-halfdead.png", Vector2(1120, 235), Vector2(95.0, 294)], ["res://assets/art/yard-v2/tree-sapling.png", Vector2(1170, 340), Vector2(48.0, 160)], ["res://assets/art/yard-v2/tree-sapling.png", Vector2(1230, 110), Vector2(48.0, 160)], ["res://assets/art/reservoir/industrial-lamp.png", Vector2(2205, 415), Vector2(50.83, 211)], ["res://assets/art/reservoir/industrial-lamp.png", Vector2(1980, 1260), Vector2(50.83, 211)], ["res://assets/art/reservoir/warning-post.png", Vector2(2225, 770), Vector2(22.5, 96)], ["res://assets/art/reservoir/supply-crate.png", Vector2(1830, 565), Vector2(39.07, 79)], ["res://assets/art/station/survey-tripod.png", Vector2(2025, 390), Vector2(41.5, 129)]]
const REST_LAMPS: Array[Vector2] = [Vector2(2205, 415), Vector2(1980, 1260)]
const YARD_LAMPS: Array[Vector2] = [Vector2(716, 986), Vector2(1120, 1052)]
const YARD_LANTERN := Vector2(362, 919)
const YARD_LEAVES: Array[Vector2] = [Vector2(402, 1110), Vector2(864, 1024), Vector2(1002, 1081)]
const YARD_SMOKE := Vector2(353, 640)
const YARD_WINDOW := Vector2(372, 806)
const TREE_POSITIONS: Array[Vector2] = [
	Vector2(110, 780), Vector2(185, 815), Vector2(95, 1290), Vector2(350, 1460), Vector2(460, 1540), Vector2(610, 1490), Vector2(1550, 280), Vector2(1660, 360), Vector2(1600, 490),
	Vector2(90, 1060), Vector2(150, 1220), Vector2(235, 1395), Vector2(170, 1410), Vector2(240, 1530),
	Vector2(260, 795), Vector2(667, 790), Vector2(900, 1180), Vector2(1015, 1290), Vector2(825, 1390),
	Vector2(1170, 555), Vector2(1168, 510), Vector2(1285, 545), Vector2(1470, 490), Vector2(1730, 510),
	Vector2(1130, 1155), Vector2(1188, 1220), Vector2(1475, 1005), Vector2(1455, 780), Vector2(1510, 870), Vector2(1640, 780), Vector2(1800, 825), Vector2(1940, 820), Vector2(2090, 835),
	Vector2(228, 1106), Vector2(280, 1160), Vector2(840, 940), Vector2(935, 820), Vector2(1137, 770), Vector2(1430, 1095),
	Vector2(1750, 310), Vector2(1705, 410), Vector2(1800, 245), Vector2(2005, 295), Vector2(2175, 270), Vector2(2330, 370), Vector2(2390, 480), Vector2(2435, 630), Vector2(2330, 775),
	Vector2(1640, 1280), Vector2(1630, 1420), Vector2(1705, 1565), Vector2(1830, 1735), Vector2(1990, 1740), Vector2(2200, 1755), Vector2(2455, 1550), Vector2(2460, 1340),
	Vector2(1820, 1300), Vector2(2495, 1245)
]

const TREE_SCALES := {Vector2(110, 780): 0.88, Vector2(260, 795): 0.76, Vector2(90, 1060): 0.82, Vector2(280, 1160): 0.74, Vector2(667, 790): 0.82, Vector2(935, 820): 0.78, Vector2(1510, 870): 0.76, Vector2(1430, 1095): 0.74, Vector2(1130, 1155): 0.84}

const MAP_SIZE := Vector2(2600, 1800)
const BUILDINGS: Array[Rect2] = [Rect2(290, 735, 330, 205), Rect2(1790, 320, 180, 130), Rect2(1920, 1320, 330, 220), Rect2(1180, 825, 190, 115)]
const ROCKS: Array[Rect2] = [Rect2(790, 790, 130, 110), Rect2(1330, 330, 180, 110), Rect2(1380, 1280, 140, 130)]
const ROAD := [Vector2(480, 1050), Vector2(625, 1050), Vector2(790, 1040), Vector2(935, 1000), Vector2(1005, 915), Vector2(1010, 795), Vector2(1065, 695), Vector2(1195, 640), Vector2(1395, 650), Vector2(1570, 620), Vector2(2120, 620)]
const SIGNS := [Vector2(990, 1000), Vector2(1970, 570), Vector2(2050, 1590)]
const SIGN_TEXT := ["调查据点｜【木牌背面的粉笔留字】\n\n顺东侧岩壁北折，是通往水塔的道路监测点；绕过木屋往西北走，是停工车间，林岚晚上常在车间南墙外值守。\n\n入夜后雾气重，别在暗处久留。要觉得耳根发紧、眼前起冷晕，赶紧退回屋檐暖灯底下缓一缓。", "浸水的巡夜残页｜【浸水的巡夜目击残页】\n\n……十月十四夜，阴，山雾极冷。\n我和老陈查到二号监测桩，明明顺着直路往东走，跨过石板却连着三次退回原桩。老陈盯着脚下的雾看了半天，低声骂了一句，说这雾不对劲，像是顺着我们的手电光往脚脖子上缠。\n\n第四次退回桩前时，老陈脚底一滑，手里的铁壳手电重重砸在青石上，灯丝啪地一下灭了。\n\n我弯腰帮他去摸手电，前后顶多两秒钟。等我拿自己的手电照过去——桩前空荡荡的，老陈整个人没了踪影，湿泥地上连半个离开的脚印都没有。\n\n最让我浑身发冷的是半个小时之后。我疯了一样绕到南边那座大门早就焊死、围墙三米多高的隐藏旧院外头，竟然听见老陈在铁门里面拼命拍门。他的嗓子隔着厚铁板传出来，哑得不像人声，一直在里头喊：\n\n「门从里头锈死了！水塔底下是空的……暗处全是影子，别没灯进来！」\n\n等我跑回车间叫上林岚拿铁撬赶回来，门里头已经一点声音都没有了……", "沈砚留存纸本｜水塔旧图与检修对照\n\n水塔管线旧图保存在这份纸本里，可带回给林岚核图；院内检修门若能从里面固定开启，也可请她沿普通路来。\n\n待送回声水库：本轮拆改后的设备复用摘要只剩‘保持响应’，所引检修附页却未附上。不能拿这句摘要代替完整的检修条件。请将这份对照交水库看护人周弥核查；原附页留在泵房门口。\n\n沈砚旁注：别只相信地图，也别把几处响应当成同一条规则。纸本夹有从据点前往回声水库的路线。"]
const BRIEFING_TEXT := "【压在铁夹下的半页防潮手记】\n\n留给后来上山的人：\n\n屋里工作台上留着前人传下来的老家伙什，进雾之前记得带上，探路定神都用得着。\n\n东边监测点那段路最近不太平。要是双脚走不明白，别跟山路硬耗——留神听听风声是在哪一步突然断掉的，或者换一种法子看看路缝底下藏着什么。去车间找林岚时说话也留点分寸，半年前她搭档老陈在东边路上没了踪影，她心里一直憋着股劲。"
const WATCH_TEXT := "【老陈的停摆怀表与夹层锡纸】\n\n（一只浸满黑泥、表蒙碎裂的黄铜怀表。指针死死卡在三点十四分，表壳外缘全是用来死命撬动铁门栓留下的深刮痕。）\n\n表盖内侧用折刀刮出的两行字：\n「林岚：别进来找我。把外头的路封死。」\n\n表壳夹层里的烟盒锡纸（铅笔头摸黑写就，边角浸着暗褐血迹）：\n「手电摔灭的那一下，脚底的石板突然软得像水。我往前迈了一步，再睁眼就已经在这座死院子里了。\n检修铁门从里头锈死了，我拿怀表壳和石块砸了半宿，门栓纹丝不动。水塔底下有个被撬开的圆形石槽，里头原本镇着的东西被人取走了，黑水正顺着槽口往外翻，暗处全是立着的冷影，一闻见活人味就往跟前凑。\n刚才我听见东墙外头有脚步声，不是林岚。那人戴着眼镜，撑着伞站在墙头高处，隔着黑雾冷冷看了我一眼，在随身的方格本上记了一笔，转身就走了。\n表停了。耳边的钟声响得脑仁快裂开了。如果有人能活着捡到这块表，替我转告林岚——不是山路吃人，是有人把镇路的东西偷走了。千万别信山顶下来的那个学者。」\n\n（主角读毕）三点十四分……老陈困死在旧院里的时刻，那个戴眼镜的学者就在墙外冷眼记着笔记。他就是从石槽里撬走「刻纹旧铜盘」的人。"
const SHEN_PAGES := "【《一阶段封压剥离记录 · 山口样本 04-甲》】\n\n（质地考究的防水方格坐标纸，分几次补记完成，钢笔字迹斯文工整，与清点间随货残单页脚的批注出自同一人之手。）\n\n剥离标的：守界会百年前布设之『缄默隔离』一号基座——山口水塔刻纹旧铜盘（编号：清退04-甲）。\n\n一、首轮剥离与意外样本（半年前）：\n1. 借「实业联合所」前期勘察名义首次入山，将母盘自水塔基座隐秘剥离。剥离后第七日，水塔下方『深层律动』自然溢出率升至 41%，道路监测点形成空间折返与明暗相移，停工车间出现非接触式异位承重。\n2. 意外样本记录（编号：陈某，男，原车间技工）：于母盘剥离第七夜，在手电摔灭的无光状态下误入旧院裂隙。经墙外连续三十小时观测，该样本未能觉醒灵视，心神过载突破临界后失能。证明普通体质无法直接承载裸露律动。\n\n二、民间投放与二次复核（三周前至半月前）：\n守界会那群庸人把如此纯粹的律动死锁在泥土下近百年，简直是暴殄天物。过去半年我私下测试母盘，始终找不到能承受『沾染』而不崩溃的活体媒介。\n三周前，我已将母盘（清退04-甲）伪装成破损铜件，混入山下旧物清点间。若有人能在夜间揭开封纸后保持理智，并顺着水塔线索一路破解山口的相移找进旧院——那他就是我苦寻半年的『适配者』。\n半月前，携工程队二次上山复核，旧院溢出率已达预期，当年陈某遗落在裂隙边缘的杂物亦随空间回流开始向外吐出。山口浅层试音至此收尾；真正庞大的共鸣源在北侧回声水库——二十年前那口没敲完的『水底沉钟』，工程队已帮我拆开消音锁。我先赴水库与山顶校准站联调主频，水库看守周弥若敢阻拦，不必理会。\n——沈砚\n\n（主角读毕）他把老陈当成实验样本活活困死在这儿，又把旧铜盘丢进清点间当鱼饵……我耳朵里那声水底沉钟，根本就是从北边回声水库传过来的共鸣。不把沈砚揪出来，我脑子里的钟声永远不会停。"
const SHARD_CARD := "【残缺定影铜片 · 奇物检视】\n\n随身奇物 / 护符槽。边缘刻着被磨去一半的古老守界会弧纹，参差不齐的断口与清点间那只「刻纹旧铜盘」严丝合缝。铜片表面常年低于活人体温，迎光细看时，铜绿底下像有极细的黑色水纹在逆向流动。\n\n佩戴后，开启「灵视感知」时的心神过载积累速率降低 25%，并能使石壁与旧器物表面隐藏的守界会刻纹清晰显影。\n\n贴身携带时，眼底的酸胀感轻了许多；可每当心神过载偏高，后颈暗处总像多出一道冰冷的呼吸，正贴着你的耳根，替你一拍一拍默数着水底的钟声。"
# The courtyard archive endpoint now serves Shen Yan's experiment pages; the constant keeps its old name for callers.
# The experiment page was tucked into the same stone trough's retained mail bag; both surface together so the
# station's two-end paper check (station.REPORT_REFERENCE) still has a receiving end to compare against.
const RETAINED_BAG := "（同一石槽里，残页底下压着一个防水留存袋）\n\n袋上端号 / 批次：D-04 / 04–06。三封报告相隔数日，落款都是沈砚，发件地为山顶校准站；纸边留着抵达压痕，转寄栏却全部空白。箱门封条注明：档案端 D-04 已撤销，停止人工转寄，抵达章不作机构签收凭据。\n\n现场观察：撤销后的旧地址仍收到报告，但没有转寄。旧信能解释消息为何断在这里，不能证明写信人此刻仍在站内。"
const ARCHIVE_REPORT := SHEN_PAGES + "\n\n" + RETAINED_BAG
const RIFT_POINT := Vector2(2280, 1570)

const ACTIVITIES := {"parts": Vector2(1224, 950), "workbench": Vector2(350, 980), "control": Vector2(2260, 590), "expedition": Vector2(650, 985), "briefing": Vector2(535, 1000), "monitor": Vector2(420, 980), "archive_endpoint": Vector2(2300, 1590), "watch": Vector2(2120, 1240), "copper_shard": Vector2(2280, 1600)}
const ACTIVITY_NAMES := {"parts": "设备棚零件箱", "workbench": "据点工作台", "control": "入口控制箱", "expedition": "据点出发牌", "briefing": "阅读值守板上的旧手记", "monitor": "读取现场监测台", "archive_endpoint": "检视石槽旁的方格实验残页", "watch": "拾取泥里的旧怀表", "copper_shard": "拾取石槽裂缝中的青铜残片"}
const COURTYARD_GATE := Rect2(2220, 1190, 80, 24)
const COURTYARD_GATE_TEXTURE := preload("res://assets/art/courtyard/service-gate-v2.png")
const COURTYARD_GATE_REGIONS: Array[Rect2] = [Rect2(112, 344, 564, 343), Rect2(760, 344, 751, 343)]
const COURTYARD_GATE_ANCHORS: Array[Vector2] = [Vector2(395, 687), Vector2(1137, 687)]
const COURTYARD_GATE_SCALE := 0.278
const COURTYARD_PATH: Array[Vector2] = [Vector2(2260, 650), Vector2(2380, 740), Vector2(2415, 900), Vector2(2415, 1060), Vector2(2340, 1120), Vector2(2260, 1150), Vector2(2260, 1260), Vector2(2290, 1280), Vector2(2290, 1370), Vector2(2335, 1400), Vector2(2335, 1540), Vector2(2340, 1620), Vector2(2210, 1620)]
const BASE_RETURN_AREA := Rect2(280, 925, 435, 195)
const WALLS: Array[Rect2] = [Rect2(1750, 1190, 470, 24), Rect2(2300, 1190, 100, 24), Rect2(1750, 1660, 650, 24), Rect2(1750, 1190, 24, 494), Rect2(2376, 1190, 24, 494)]

var courtyard_gate_open: bool = false
var parts_taken: bool = false
var monitor_installed: bool = false
var font: Font
var props: Dictionary = {}
var rift: Node2D
var courtyard_shades: Array[Node2D] = []
var post_shade: Node2D
var fog_sprites: Array[Sprite2D] = []
var seam_motes: Array[Sprite2D] = []
var fog_phase: float = 0.0
var shard_phase: float = 0.0
var porch_glow: GradientTexture2D

func _ready() -> void:
	font = Art.font()
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	porch_glow = Art.soft_disc(Color(1.0, 0.59, 0.28, 0.20))
	var dusk := CanvasModulate.new()
	dusk.color = Color(0.46, 0.58, 0.69)
	add_child(dusk)
	var porch_lamp := PointLight2D.new()
	porch_lamp.texture = Art.soft_disc(Color.WHITE)
	porch_lamp.position = Vector2(465, 940)
	porch_lamp.color = Color(1.0, 0.66, 0.34)
	porch_lamp.energy = 1.10
	porch_lamp.texture_scale = 2.2
	add_child(porch_lamp)
	porch_lamp.add_to_group("safe_light_zones")
	porch_lamp.set_meta("zone_radius", 128.0 * porch_lamp.texture_scale * 0.6)
	var mist := Art.soft_disc(Color.WHITE)
	for entry: Dictionary in [{"point": Vector2(1000, 1140), "scale": Vector2(3.6, 0.75), "density": 0.20}, {"point": Vector2(2110, 250), "scale": Vector2(4.2, 2.4), "density": 0.78}, {"point": Vector2(2140, 1500), "scale": Vector2(3.6, 0.95), "density": 0.30}]:
		var fog := Sprite2D.new()
		fog.texture = mist
		fog.position = entry.point
		fog.scale = entry.scale
		fog.z_index = 4
		fog.set_meta("rest_position", entry.point)
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/ground_mist.gdshader")
		material.set_shader_parameter("density", entry.density)
		material.set_shader_parameter("seed_offset", Vector2(fog_sprites.size() * 13.7, 2.9))
		fog.material = material
		add_child(fog)
		fog_sprites.append(fog)
	var mote_texture := Art.soft_disc(Color(0.35, 0.86, 0.91, 0.6))
	for point: Vector2 in [Vector2(2078, 452), Vector2(2148, 425), Vector2(2164, 484), Vector2(2108, 392)]:
		var mote := Sprite2D.new()
		mote.texture = mote_texture
		mote.scale = Vector2(0.045, 0.045)
		mote.position = point
		mote.z_index = 4
		mote.set_meta("rest_position", point)
		add_child(mote)
		seam_motes.append(mote)
	for rect in BUILDINGS + ROCKS:
		_add_collision(rect)
	for rect in [Rect2(-40, -40, 2680, 40), Rect2(-40, 1800, 2680, 40), Rect2(-40, 0, 40, 1800), Rect2(2600, 0, 40, 1800)]:
		_add_collision(rect)
	# The closed inner gate preserves anomaly-only first access.
	for rect in WALLS:
		_add_collision(rect)
	for index in BUILDINGS.size():
		var building := EnvironmentBuilding.new()
		building.footprint = BUILDINGS[index]
		building.art_index = index
		building.player = $Player
		add_child(building)
	for point: Vector2 in TREE_POSITIONS:
		var tree := EnvironmentTree.new()
		tree.position = point
		tree.scale = Vector2.ONE * float(TREE_SCALES.get(point, 1.0))
		if YARD_TREES.has(point):
			var dress: Array = YARD_TREES[point]
			tree.texture_override = load(YARD_DIR + dress[0] + ".png")
			tree.override_pivot = dress[1]
			tree.radius = dress[2]
		add_child(tree)
	for entry: Array in YARD_PROPS:
		add_child(GroundCover.new(entry[1], load(YARD_DIR + entry[0] + ".png"), entry[2], $Player, entry[3]))
	for entry: Array in YARD_SOLIDS:
		var image: Texture2D = load(YARD_DIR + entry[0] + ".png")
		var image_rect := Rect2(-entry[2] * 0.5, image.get_size() * 0.5)
		var solid := EnvironmentProp.new(entry[1], image_rect, entry[3], $Player, func(canvas: CanvasItem) -> void: canvas.draw_texture_rect(image, image_rect, false))
		solid.baked_shadow = true
		add_child(solid)
	for point: Vector2 in YARD_LEAVES:
		add_child(GroundCover.new(point, load(YARD_DIR + "leaf.png"), Vector2(12, 20), $Player))
	add_child(YardAtmosphere.new(self))
	for id: String in ACTIVITIES:
		var bounds := Rect2(-35, -48, 70, 40)
		var footprint := Rect2(-26, -22, 52, 12)
		match id:
			"briefing":
				bounds = Rect2(-28, -88, 56, 86)
				footprint = Rect2(-22, -12, 44, 10)
			"expedition":
				bounds = Rect2(-28, -70, 56, 70)
				footprint = Rect2(-5, -5, 10, 10)
			"workbench":
				bounds = Rect2(-35, -58, 70, 45)
				footprint = Rect2(-26, -30, 52, 16)
			"parts":
				bounds = Rect2(-27, -17, 54, 38)
				footprint = Rect2(-22, -2, 44, 14)
			"control":
				bounds = Rect2(-16, -24, 32, 54)
				footprint = Rect2(-12, 12, 24, 16)
			"monitor":
				bounds = Rect2(-23, -70, 46, 65)
				footprint = Rect2(-16, -22, 32, 15)
			"archive_endpoint":
				bounds = Rect2(-23, -86, 46, 86)
				footprint = Rect2(-8, -8, 16, 10)
			"watch":
				bounds = Rect2(-12, -10, 24, 10)
				footprint = Rect2(0, 0, 0, 0)
			"copper_shard":
				bounds = Rect2(-12, -10, 24, 10)
				footprint = Rect2(0, 0, 0, 0)
		props[id] = EnvironmentProp.new(ACTIVITIES[id], bounds, footprint, $Player, _draw_prop.bind(id))
		add_child(props[id])
	props.copper_shard.set_present(false)
	# 水塔南侧基座的溢出裂隙与两只绕塔巡逻的冷影。
	rift = TowerRift.new()
	rift.position = RIFT_POINT
	add_child(rift)
	var shade_spawns: Array = [
		{"at": Vector2(2150, 1400), "patrol": [Vector2(2150, 1400), Vector2(2290, 1355), Vector2(2170, 1520)]},
		{"at": Vector2(2320, 1520), "patrol": [Vector2(2320, 1520), Vector2(2180, 1580), Vector2(2330, 1430)]},
	]
	for entry: Dictionary in shade_spawns:
		var shade := ThreatEntity.new()
		shade.position = entry.at
		var patrol: Array[Vector2] = []
		patrol.assign(entry.patrol)
		shade.patrol_points = patrol
		shade.aura_radius = 120.0
		shade.aura_rate = 2.0
		shade.notice_radius = 90.0
		shade.speed = 55.0
		shade.target = $Player
		add_child(shade)
		courtyard_shades.append(shade)
	# 监测点东侧林地一只徘徊的冷影。
	post_shade = ThreatEntity.new()
	post_shade.position = Vector2(2240, 430)
	var post_patrol: Array[Vector2] = []
	post_patrol.assign([Vector2(2240, 430), Vector2(2350, 470), Vector2(2280, 560)])
	post_shade.patrol_points = post_patrol
	post_shade.aura_rate = 8.0
	post_shade.notice_radius = 150.0
	post_shade.target = $Player
	add_child(post_shade)
	# 西北角暖灯作为院内安全灯区，半径放宽到 ~150。
	var lamp_zone := REST_LAMPS[1] + Vector2(-13.27, -76.35)
	for zone: Node in get_tree().get_nodes_in_group("safe_light_zones"):
		if zone is Node2D and (zone as Node2D).global_position.distance_to(lamp_zone) <= 20.0:
			zone.set_meta("zone_radius", 150.0)
	for entry: Array in REST_WALLS:
		var wall: Rect2 = entry[0]
		add_child(GroundCover.new(wall.position, load("res://assets/art/district-rest/" + entry[1] + ".png"), entry[2], $Player, entry[3]))
	for entry: Array in REST_DECOR:
		add_child(GroundCover.new(entry[1], load(entry[0]), entry[2], $Player))
	props.courtyard_gate = EnvironmentProp.new(Vector2(COURTYARD_GATE.get_center().x, COURTYARD_GATE.end.y), courtyard_gate_image_bounds(), Rect2(-40, -24, 80, 24), $Player, _draw_courtyard_gate)
	props.courtyard_gate.baked_shadow = true
	add_child(props.courtyard_gate)
	for index in SIGNS.size():
		var bounds := Rect2(-22, -60, 44, 60)
		var footprint := Rect2(-5, -5, 10, 10)
		if index == 2:
			bounds = Rect2(-35, -46, 70, 40)
			footprint = Rect2(-26, -22, 52, 14)
		props["sign_%d" % index] = EnvironmentProp.new(SIGNS[index], bounds, footprint, $Player, _draw_sign.bind(index))
		add_child(props["sign_%d" % index])
	var tower := EnvironmentProp.new(Vector2(2280, 1495), Rect2(-40, -145, 80, 145), Rect2(-24, -23, 48, 18), $Player, _draw_tower)
	add_child(tower)
	for item: Dictionary in [{"point": Vector2(255, 945), "index": 2, "size": Vector2(90, 78)}, {"point": Vector2(660, 935), "index": 3, "size": Vector2(74, 58)}, {"point": Vector2(1955, 1290), "index": 4, "size": Vector2(92, 40)}, {"point": Vector2(845, 665), "index": 4, "size": Vector2(92, 40)}, {"point": Vector2(945, 665), "index": 3, "size": Vector2(60, 48)}]:
		var size: Vector2 = item.size
		var bounds := Rect2(Vector2(-size.x * 0.5, -size.y), size)
		add_child(EnvironmentProp.new(item.point, bounds, Rect2(-size.x * 0.40, -10, size.x * 0.8, 10), $Player, _draw_dressing.bind(item.index, bounds)))
	sync_props()
	for collision: CollisionShape2D in find_children("*", "CollisionShape2D", true, false):
		if collision.get_parent() is StaticBody2D:
			var caster := preload("res://scripts/collision_shadow.gd").new()
			caster.name = "ShadowCaster"
			collision.add_child(caster)

func _process(delta: float) -> void:
	if Art.reduced_motion:
		return
	fog_phase = fmod(fog_phase + delta * 0.10, TAU)
	if props.copper_shard.present:
		shard_phase = fmod(shard_phase + delta, TAU)
		props.copper_shard.queue_redraw()
	for index in fog_sprites.size():
		var fog := fog_sprites[index]
		(fog.material as ShaderMaterial).set_shader_parameter("phase", fog_phase)
		fog.position = fog.get_meta("rest_position") + Vector2(sin(fog_phase + index * 1.7) * 24.0, cos(fog_phase * 0.7 + index) * 7.0)
	for index in seam_motes.size():
		seam_motes[index].position = seam_motes[index].get_meta("rest_position") + Vector2(sin(fog_phase + index) * 3.0, cos(fog_phase * 2.0 + index) * 4.0)

func _draw_dressing(canvas: CanvasItem, index: int, bounds: Rect2) -> void:
	Art.slice_prop(canvas, index, bounds)

func sync_props() -> void:
	props.monitor.set_present(monitor_installed)

# 聚光加锚定信标把溢出源压回石槽：换镇压贴图、遣散冷影、露出铜片拾取点。
func suppress_rift() -> void:
	if is_instance_valid(rift):
		rift.suppressed = true
		rift.queue_redraw()
	for shade: Node2D in courtyard_shades:
		if is_instance_valid(shade):
			shade._disperse()
			shade.queue_free()
	courtyard_shades.clear()
	props.copper_shard.set_present(true)
	queue_redraw()

# 读档回放现场状态；压制事实与铜片是否已拾取由调查记录/装备判断。
func apply_rift_state(suppressed: bool, shard_taken: bool) -> void:
	if is_instance_valid(rift):
		rift.suppressed = suppressed
		rift.queue_redraw()
	if suppressed:
		for shade: Node2D in courtyard_shades:
			if is_instance_valid(shade):
				shade.queue_free()
		courtyard_shades.clear()
	props.copper_shard.set_present(suppressed and not shard_taken)
	queue_redraw()

func _draw_tower(canvas: CanvasItem) -> void:
	Art.prop(canvas, 7, Rect2(-40, -145, 80, 145))

func _draw_sign(canvas: CanvasItem, index: int) -> void:
	if index == 2:
		Art.prop(canvas, 14, Rect2(-35, -46, 70, 40))
		return
	Art.slice_prop(canvas, 1, Rect2(-22, -60, 44, 60))

func _draw_prop(canvas: CanvasItem, id: String) -> void:
	match id:
		"briefing":
			Art.slice_prop(canvas, 0, Rect2(-28, -88, 56, 86))
		"expedition":
			Art.slice_prop(canvas, 1, Rect2(-28, -70, 56, 70))
		"monitor":
			Art.prop(canvas, 10, Rect2(-23, -70, 46, 65))
			canvas.draw_circle(Vector2(2, -46), 4, Color("b7d6b0"))
		"workbench":
			Art.prop(canvas, 8, Rect2(-35, -58, 70, 45))
		"parts":
			if not parts_taken:
				Art.prop(canvas, 9, Rect2(-27, -17, 54, 38))
			else:
				canvas.draw_rect(Rect2(-23, -12, 46, 24), Color("665e49"))
		"control":
			Art.prop(canvas, 10, Rect2(-16, -24, 32, 54))
		"archive_endpoint":
			Art.slice_prop(canvas, 7, Rect2(-23, -86, 46, 86), Color("b8c7b4"))
		"watch":
			canvas.draw_rect(Rect2(-12, -6, 24, 7), Color("2e3b35"))
			canvas.draw_circle(Vector2(0, -5), 5.5, Color("8d7a52"))
			canvas.draw_arc(Vector2(0, -5), 4.0, 0.0, TAU, 10, Color("3d423b"), 1.0, true)
		"copper_shard":
			var breath := (sin(shard_phase) + 1.0) * 0.5
			canvas.draw_circle(Vector2(0, -5), 25.0, Color(0.498, 0.839, 0.816, 0.10 + breath * 0.08))
			canvas.draw_circle(Vector2(0, -5), 18.0, Color(0.498, 0.839, 0.816, 0.07 + breath * 0.06))
			canvas.draw_texture_rect(SHARD_ICON, Rect2(-14, -16, 28, 28), false)
		_:
			Art.prop(canvas, 14, Rect2(-35, -48, 70, 40))

func _add_collision(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collision.shape = shape
	body.position = rect.get_center()
	body.add_child(collision)
	add_child(body)

func nearby_sign(point: Vector2) -> int:
	for index in SIGNS.size():
		if props["sign_%d" % index].can_interact(point, 90.0):
			return index
	return -1

func _draw() -> void:
	# The whole 2600x1800 district is painted now: base yard plate, then the north and east bands (40 px blends at
	# x1760..1800 / y450..490). All share the gentle x1.12 lift; the cold CanvasModulate still applies on top.
	# Old flat grass, patches, trail ribbons and wall slabs are no longer drawn; paths and collisions are unchanged.
	draw_texture_rect(YARD_GROUND, YARD_RECT, false, LIFT)
	draw_texture_rect(REST_NORTH, Rect2(0, 0, 1800, 490), false, LIFT)
	draw_texture_rect(REST_EAST, Rect2(1760, 0, 840, 1800), false, LIFT)
	for rect in ROCKS:
		Art.prop(self, 6, rect.grow(8))
	draw_texture_rect(porch_glow, Rect2(300, 875, 330, 250), false)


func set_courtyard_gate_open(opened: bool) -> void:
	if courtyard_gate_open == opened:
		return
	courtyard_gate_open = opened
	props.courtyard_gate.collision_layer = 0 if opened else 1
	props.courtyard_gate.bounds = courtyard_gate_image_bounds()
	props.courtyard_gate.queue_redraw()
	queue_redraw()

func courtyard_gate_inside(point: Vector2) -> bool:
	return Rect2(1774, COURTYARD_GATE.end.y + 13, 602, 433).has_point(point)

func courtyard_gate_name(point: Vector2) -> String:
	if courtyard_gate_open:
		return "检查已固定开启的检修门"
	return "拉开内插销并固定门扇" if courtyard_gate_inside(point) else "检查从里面插住的检修门"

func courtyard_gate_image_bounds() -> Rect2:
	var index := int(courtyard_gate_open)
	return Rect2((COURTYARD_GATE_REGIONS[index].position - COURTYARD_GATE_ANCHORS[index]) * COURTYARD_GATE_SCALE, COURTYARD_GATE_REGIONS[index].size * COURTYARD_GATE_SCALE)

func _draw_courtyard_gate(canvas: CanvasItem) -> void:
	for side: float in [-1.0, 1.0]:
		Art.soft_shadow(canvas, Rect2(Vector2(side * 59 - 14, -4), Vector2(30, 12)))
	if not courtyard_gate_open:
		Art.soft_shadow(canvas, Rect2(-44, -4, 88, 12))
	canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	canvas.draw_texture_rect_region(COURTYARD_GATE_TEXTURE, courtyard_gate_image_bounds(), COURTYARD_GATE_REGIONS[int(courtyard_gate_open)])

func nearby_activity(point: Vector2) -> String:
	var nearest := "courtyard_gate" if props.courtyard_gate.can_interact(point, 80.0) else ""
	var distance: float = point.distance_to(props.courtyard_gate.global_position) if not nearest.is_empty() else INF
	for id: String in ACTIVITIES:
		if id == "monitor" and not monitor_installed:
			continue
		var candidate: float = point.distance_to(ACTIVITIES[id])
		if candidate < distance and props[id].can_interact(point, 80.0):
			nearest = id
			distance = candidate
	return nearest

func walkable_position(point: Vector2) -> bool:
	if resident_blocks_position(point) or tree_blocks_position(point) or prop_blocks_position(point):
		return false
	if point.x >= 6000.0:
		return $Station.walkable_position(point)
	if point.x >= 3000.0:
		return $Reservoir.walkable_position(point)
	if not Rect2(14, 14, 2572, 1772).has_point(point):
		return false
	for rect in BUILDINGS + ROCKS + WALLS:
		if rect.grow(14).has_point(point):
			return false
	return $District.walkable_position(point) and $RoadAnomaly.walkable_position(point)

func resident_blocks_position(point: Vector2) -> bool:
	for body: StaticBody2D in get_tree().get_nodes_in_group("resident_bodies"):
		if body.blocks_point(point):
			return true
	return false

func tree_blocks_position(point: Vector2) -> bool:
	for body: StaticBody2D in get_tree().get_nodes_in_group("tree_bodies"):
		if body.blocks_point(point):
			return true
	return false

func separate_from_blocker(point: Vector2, occupied: Array[Vector2] = []) -> Vector2:
	var workshop := Rect2(140, 72, 900, 552)
	var in_workshop := workshop.has_point(point)
	if resident_blocks_position(point) or tree_blocks_position(point) or prop_blocks_position(point) or (in_workshop and not walkable_position(point)):
		var offsets: Array[Vector2] = [Vector2(0, 40), Vector2(-40, 0), Vector2(40, 0), Vector2(0, -40), Vector2(0, 64), Vector2(-64, 0), Vector2(64, 0), Vector2(0, -64), Vector2(-40, 40), Vector2(40, 40), Vector2(-40, -40), Vector2(40, -40)]
		# Old room saves can now overlap the projected rear wall; keep them in the same bay.
		if in_workshop:
			for radius: int in range(80, 337, 16):
				for direction: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2(-1, 1).normalized(), Vector2(1, 1).normalized(), Vector2(-1, -1).normalized(), Vector2(1, -1).normalized()]:
					offsets.append(direction * radius)
		for offset: Vector2 in offsets:
			var candidate := point + offset
			if in_workshop and (not workshop.has_point(candidate) or (point.x < $District.GATE.get_center().x) != (candidate.x < $District.GATE.get_center().x)):
				continue
			if not walkable_position(candidate):
				continue
			var clear := true
			for other: Vector2 in occupied:
				if candidate.distance_to(other) < 24.0:
					clear = false
					break
			if clear:
				return candidate
	return point

func prop_blocks_position(point: Vector2) -> bool:
	for body: StaticBody2D in get_tree().get_nodes_in_group("prop_bodies"):
		if body == props.get("courtyard_gate") and courtyard_gate_open:
			continue
		if body.blocks_point(point):
			return true
	return false

func location_name(point: Vector2) -> String:
	if point.x >= 6000.0:
		return "山顶校准站"
	if point.x >= 3000.0:
		return "回声水库"
	if Rect2(140, 100, 900, 620).has_point(point):
		return "停工车间"
	if Rect2(1750, 1190, 650, 494).has_point(point):
		return "隐藏旧建筑"
	if point.distance_to(Vector2(2120, 580)) < 400.0:
		return "道路监测点"
	if point.distance_to(ACTIVITIES.parts) < 220.0:
		return "设备棚"
	if point.distance_to(Vector2(480, 1050)) < 350.0:
		return "调查据点"
	return "山口野外"
