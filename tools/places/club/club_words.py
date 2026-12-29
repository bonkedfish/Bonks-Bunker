#!/usr/bin/env python3
"""club_words.py - D-227 everything there is to read at the Kearney Country Club: writes data/lore/hotels_club.json (PlaceNote reads it; new words and moved sheets need no build).
Run from the project root. at = metres in the place's own frame, on the thing it lies on; a sheet is read from its +z side, yaw turns it. All names are made up."""
import json
H = "kcc_clubhouse"
N = {}


def note(id, at, yaw, look, title, text, place=H, **o): N["club_" + id] = {"place": place, "at": at, "yaw": yaw, "look": look, "title": title, "text": text, **o}


note("list", [-9.75, .90, 2.0], 90, "clipboard", "The Waiting List",
     "KEARNEY COUNTRY CLUB - APPLICANTS\n\n  1. LUND, G.  -  11 yrs 2 mo  -  crossed out, \"ADMITTED (see chairman)\"\n  2. OAKES, M.  -  9 yrs  -  ADMITTED\n  3. TILLER, R. & L.  -  9 yrs  -  ADMITTED, separately\n  4. A lady with a bag  -  4 hrs  -  deceased, chair 3\n  5. A gentleman, no tie  -  2 days  -  deceased, chair 1\n  6. \"Dave\"  -  not a member's name\n\nPlease take a seat. Your application is important to somebody.")
note("rules", [-18.86, 1.65, -.2], 90, "wall", "House Rules",
     "1. Collars.\n2. No denim. We can tell.\n3. Members do not run. Guests may, briefly.\n4. Weapons are checked at the cloak room. Golf clubs are not weapons. Golf clubs are golf clubs.\n5. A member may shoot a guest. A guest may not shoot a member. A member may not shoot a member on the green.\n6. Replace your divots.\n7. The chairman's name is said in full.")
note("ledger", [-21.5, 4.36, -1.75], 90, "clipboard", "Membership Ledger, 1968 to the end",
     "The last real page is in blue ink:\n\"All 212 members have signed out and gone home. Coffee was served. Pell, H., will lock up.\"\n\nThe next page is in black, and starts again at number one:\n\n1. WINTHROP, Prescott Lyle, III, Chairman.\n   Under the ink you can still read the pencil: LUND, Gary. Car wash. Applied nine times.\n   Reason for joining: \"I have washed every car in that lot. I would like to park in it.\"\n   Reason for refusal: \"Any day now.\"\n\n2 to 31. The rest of the waiting list, in order.",
     flag="sq_club_ledger")
note("minutes", [-12.4, 4.39, .4], 0, "paper", "Minutes, first meeting of the new membership",
     "Present: everybody who was on the list and still had shoes.\n\nMOVED that we are now the club. Carried.\nMOVED that there is a dress code. Carried.\nMOVED that there is a waiting list. Mr. Tiller asked what for, as there is nobody left to wait. The chairman said that a club without a waiting list is a shed. Carried.\nMOVED that Mr. Tiller be fined. Carried.\n\nThe meeting closed with a round of golf, and one death (Tiller, rough, 7th).")
note("fines", [-4.6, 1.7, -13.62], 180, "wall", "Fines",
     "OAKES, M. - brown shoes after six - 5 caps\nHASK - laughed - 10 caps\nTILLER, L. - asked where Mr. Tiller was - 10 caps\nBRIGG - slow play - 20 caps\nBRIGG - slow play - left thumb\nVOSS, D. - said \"golfing\" as a verb - 5 caps\nCADDIE (big one) - spoke\n\nPay at the bar. Interest is applied with a putter.")
note("application", [-21.0, .92, -9.1], 0, "paper", "A letter, folded very often",
     "Dear Mr. Lund,\n\nThank you for your letter, your ninth. The committee was charmed again.\n\nWhile we cannot offer you a place this year, several members speak warmly of you, and Mrs. Pell says her Buick has never looked better. Please do not lose heart. It could be any day now.\n\nYours,\nthe Secretary\n\n(On the back, in pencil, forty or fifty times, first clumsy and then very good: Prescott Lyle Winthrop III. Prescott Lyle Winthrop III.)")
note("evening", [-9.0, 1.24, -11.75], 0, "paper", "Bar tab, the last evening",
     "Table 2, fourteen coffees. Table 5, the good Scotch, all of it, no charge.\n\nThey said on the radio to stay where we were, so of course everybody left. Nobody pushed. Dr. Marsh carried the coats out. The staff got the van because it was the only thing with a full tank. Somebody turned the piano lid down.\n\nMr. Pell sat here till the end with his putter. He said he would catch up.\n\nTips: 340 dollars. I left them in the jar. Somebody will be back.\n- Joanie, bar")
note("menu", [4.6, 1.06, -20.5], 90, "clipboard", "Tonight's Menu",
     "MEMBERSHIP DINNER, NIGHT 611\n\nSoup of the day (Tuesday's)\nPheasant (pigeon)\nPotatoes, turned\nCheese board (board)\n\nThe chairman sends everything back once. Cook it, carry it out, carry it back, wait four minutes, carry it out.\n\nIf he asks for the Winthrop family recipe, there is no Winthrop family recipe. Say it is \"nearly right\".")
note("caddie", [5.4, 3.62, -22.0], 20, "paper", "A caddie's tally",
     "Carried today: 3 bags, 1 table, 1 member.\n\nThey do not know our names. They say \"caddie\" and whichever is nearest goes. We have started answering for each other. Bo has been hit twice for things I did, and he says that is what friends are for.\n\nThe key to the money room is in his nightstand. We all know. Nobody has said it out loud, so I am writing it down small.")
note("sauna", [-5.72, .60, -21.2], 270, "paper", "A towel with writing on it",
     "BET WITH HASK: that I stay in longer.\n\nHour 1. Fine.\nHour 2. He has gone for a drink. That counts as losing.\nHour 3. The door is stuck, or he is leaning on it. Either way I am winning.\n\nTell them I won.")
note("dues", [6.6, -3.38, -13.0], 0, "clipboard", "The Dues",
     "Monthly dues are caps, ammunition, silver, or somebody else's.\n\nArrears will be posted at the bar.\nFirst arrears: a letter.\nSecond arrears: a visit.\nThird arrears: you are a caddie now.\n\nTotal in the cage: \"sufficient\". He will not tell us. He comes down on Sundays and counts it, and he hums. It is the jingle from the car wash.")
note("mirror", [8.88, 4.40, -7.7], 270, "paper", "The chairman's desk, bottom drawer",
     "HOW DO YOU DO. Not \"hi\".\nIt is a DRIVER, not \"the big one\".\nRoman numerals: the third is THREE LINES.\nDo not say \"no problem\". Say \"naturally\".\nDo not look at the cars.\n\nAlden Pryce Hollis (too much?)\nPrescott Winthrop\nPrescott Lyle Winthrop\nPRESCOTT LYLE WINTHROP III. That is him. That is who they should have let in.")
note("speech", [15.0, .64, -20.6], 180, "tape", "Chairman's address",
     "(A hall. Cutlery. Somebody taps a glass.)\n\n\"Members. MEMBERS. Eleven years they told us: any day now. Well.\"\n(Laughter.)\n\"There are people at the gate tonight. They are cold, they are polite, they have brought a pie. And I want you all to look out of that window at them, and wave.\"\n(A long pause.)\n\"...Any day now.\"\n(Applause. It goes on much too long, because nobody wants to be the first to stop.)")
note("pell", [-14.5, 1.4, -19.2], 90, "none", "Inside locker PELL",
     "Harriet,\n\nI said I would only be a minute. They came up the drive in a line, in their good shoes, and I thought: well, at last, somebody came back.\n\nThe young man from the car wash asked for my chair. He asked very nicely. I told him what we always told him. I should not have smiled.\n\nThe putter is behind the ice machine. Do not come up here for me.\n\nH.")
note("card", [-17.2, 1.19, -19.42], 90, "paper", "Scorecard, club championship",
     "WINTHROP   3 3 2 1 3 2 1 1 2   \"18\"\nOAKES      5 6 5 dnf\nHASK       4 4 5 7 (counted aloud) dnf\nVOSS       6 7 6 6 8 7 6 7 9   \"honest\"\n\nMarker: a caddie.\nThe chairman had a hole in one on the fourth, the seventh and the eighth. Nobody saw them. Nobody was asked to.\n\nThere is a real one, on a brass plate in the foyer: H. Pell, fourth hole, 162 yards. He had it unscrewed. The holes are still there.")
note("greens", [4.12, 1.19, 1.4], 270, "clipboard", "Greenkeeper's book", "Mow 1, 2, 9, 10, 11 and 18. He looks at those from the balcony. Leave the rest.\n\nTruth is the rest looks better. Bluestem on 13 up to my belt. Killdeer nesting in the fairway bunker on 15. I walk the mower out there on Thursdays with the blade up, so it sounds like work.\n\nThe goose on 4 is not to be shot. The goose was here before any of us.", place="kcc_greenkeeper")
note("halfway", [-2.2, 1.07, -2.86], 0, "paper", "Under the ketchup", "To whoever has the snack stand next:\n\nThe key sticks. Kick low. The members will ask if you know who they are. Say yes. They do not know either.\n\nIf you want out, go east past the ninth tee when the fog is in. Three of us have. Nobody counts caddies.", place="kcc_halfway")
note("cart", [6.2, .57, 2.7], 180, "paper", "Cart barn rota", "MON  polish 7, 9, 11\nTUE  polish 7, 9, 11\nWED  cart 7 is in the pool. Mr. Brigg says it was like that.\nTHU  go in and get the balls out of the pool, do NOT mention the cart\nFRI  bags on at dawn. He walks fast when he is losing, and he shoots the slowest.\n\nNobody has charged a cart in a year. They sit in them. They make the noise.", place="kcc_cart_barn")

note("greens2", [4.1, 1.19, .75], 180, "paper", "Under a coffee cup", "They asked me to join. The committee. I would get a yellow shirt.\n\nI said I would think about it. I have been thinking about it for five months, slowly, on a mower.", place="kcc_greenkeeper")
note("halfway2", [1.75, 1.06, 2.4], 180, "paper", "By the sink, in capitals", "MEMBERS: the beer fridge is for MEMBERS.\nCADDIES: we count them.\n\n(Below, in another hand:)\nyou count to twenty and then you start again. we have watched you", place="kcc_halfway")
note("cart2", [6.9, .14, 3.5], 180, "paper", "By the caddies' beds", "Bag tags, still on:\nPELL, HAROLD. MARSH, DR. ANSEL, J. WINTHROP (new, over something scratched out).\n\nThe Pell bag is not to be carried by anybody. Nobody told us that. Nobody had to.", place="kcc_cart_barn")
note("pool", [-3.4, 1.07, -2.36], 0, "paper", "Snack bar, what is left", "Pool opens: when there is water.\nWater arrives: when there is a pool.\n\nThey still come down with towels. They lie there all afternoon, round a hole with a golf cart in it, and turn over at the half hour. I ring the bell for them. It is the only thing I do here that anybody thanks me for.", place="kcc_pool_house")
note("pool2", [4.0, .62, 1.9], 180, "paper", "A towel tag", "TOWEL 14. If lost, return to the desk.\n\nIf the desk is lost, keep the towel. If you are lost, the hatch behind the kitchen is not locked. It has never been locked. They would have to admit that they have a back door.", place="kcc_pool_house")

if __name__ == "__main__":
    open("data/lore/hotels_club.json", "w").write('{\n\t"note": "Written by tools/places/club/club_words.py (D-227): change it there.",\n\t"notes": {\n%s\n\t}\n}\n' % ",\n".join("\t\t%s: %s" % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in N.items()))
    json.load(open("data/lore/hotels_club.json")); print("club words: %d notes" % len(N))
