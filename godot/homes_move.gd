extends RefCounted
## Written by tools/godot-art/homes.py. Part: atlas x, y, w, h, place x, y, joint x, y, motion, how far, how fast, under the painting.
const STILL=["Bakery", "Barracks", "Castle", "Church", "Gate", "Hospital", "Library", "Mage tower", "Market", "Mill", "Mine", "Port", "Quarry", "Sawmill", "School", "Stables", "Tavern", "Town hall", "Watchtower"]
const PARTS={
	"Mill":[[0,0,169,159,60,18,153,97,"spin",1,0.55,false]],
	"Sawmill":[[218,0,71,71,17,133,52,168,"spin",1,1.1,true],[0,161,55,57,156,132,183,160,"spin",1,9.0,true]],
	"Quarry":[[171,0,45,92,197,66,219,64,"swing",5,1.1,false]],
	"Church":[[44,220,23,30,144,63,155,64,"swing",16,2.6,false]],
	"School":[[69,220,23,30,144,63,155,64,"swing",16,2.6,false],[0,0,0,0,0,0,155,147,"clock",13,0,false],[233,220,38,22,159,11,159,21,"flag",1,6.5,false]],
	"Town hall":[[0,0,0,0,0,0,137,113,"clock",13,0,false],[191,220,40,22,130,16,130,26,"flag",1,6.5,false]],
	"Castle":[[458,220,26,16,62,58,62,66,"flag",1,6.5,false],[94,220,51,27,133,16,133,29,"flag",1,6.5,false],[354,220,35,19,196,58,196,67,"flag",1,6.5,false]],
	"Barracks":[[147,220,42,24,69,40,69,51,"flag",1,6.5,false],[312,220,40,21,194,53,194,63,"flag",1,6.5,false]],
	"Gate":[[391,220,31,19,61,33,61,42,"flag",1,6.5,false],[424,220,32,19,164,33,195,42,"flag",-1,6.5,false]],
	"Library":[[273,220,37,22,133,17,133,27,"flag",1,6.5,false]],
	"Watchtower":[[0,256,30,15,130,41,130,49,"flag",1,6.5,false]],
	"Tavern":[[291,0,57,67,193,99,221,96,"swing",3.2,1.7,false]],
	"Bakery":[[350,0,57,67,193,99,221,96,"swing",3.2,1.7,false]],
	"Hospital":[[409,0,58,67,6,99,34,96,"swing",3.2,1.7,false]],
	"Port":[[262,161,36,40,209,115,227,112,"swing",3.2,1.7,false],[433,161,54,34,89,136,115,135,"hang",2.2,1.6,false],[0,220,42,34,154,136,174,135,"hang",2.2,1.6,false]],
	"Stables":[[300,161,36,40,209,115,227,112,"swing",3.2,1.7,false],[338,161,48,37,88,136,98,172,"nod",5,1.3,false],[388,161,43,37,152,136,162,172,"nod",5,1.0,false]],
	"Mine":[[57,161,23,49,141,98,152,99,"swing",7,1.9,false]],
	"Mage tower":[[210,161,50,43,163,101,187,123,"spin",1,0.8,false]],
	"Market":[[82,161,126,46,82,50,144,56,"line",2.4,2.6,false]],
}
## homes_tiers.webp holds two cells for each: humble, then grand.
const TIERS=["House", "Farm", "Mill", "Sawmill", "Quarry", "Forge", "Market", "Tavern", "Church", "Mage tower", "Barracks", "Mine", "Stables", "Town hall", "Castle", "Bakery", "Gate", "School", "Library", "Wall", "Watchtower", "Port", "Hospital", "Warehouse"]
