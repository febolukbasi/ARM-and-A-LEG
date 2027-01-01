"""Reads everything people say in the game and writes down who speaks which words: no stage directions, no narration.
Usage: script.py            prints the lines that mix speech and narration, to check by eye."""
import glob, hashlib, json, re, sys

NARRATED = set("""roland/s_wob critic/t_guest florian/offer2 florian/hop sillage/closed femur/c_teeth femur/c_slap molar/floss molar/m_run molar/m_choice
molar/m_drill ida/hand grounded/trolley grounded/sack grounded/smooth grounded/haul grounded/polite grounded/voucher desmond/e_me desmond/d_war desmond/e_empire sillage/v_cork linda/k_throw
nick/a_gang2 oliver/o_good brother/grateful brother/fine collective/y_ask collective/y_give collective/y_wres vesper/g_love vesper/g_bell mrh/h_leg mrh/h_hold mrh/h_pic
gary/n_gary2 shanks/v_grab shanks/v_bite brimble/c_hatno suds/c_spano stamp/l_better stamp/h_rise stamp/h_up2 palm/p_brave palm/p_drum palm/p_hand
critic/p_bored linda/k_right linda/k_jump oops/b_three oops/b_slap oops/b_in oops/b_up mikes/m_still mikes/m_who desmond/d_boom tibia/di_bad roland/s_swap other/playing""".split())
QUOTING = set("moira/described".split())                        # starts with a quotation, but it's all their own words

CUT = [" He sits down on a crate and cries for a bit. It's the good sort.", " He takes it off and hands it to you, and hops the third act as a crane. It gets a standing ovation, from the half who can.",
       " He gives you his apron. There's a pocket in it where a hand used to go.", " Somebody across the road opens a window to hear this better. By the end you're both shouting recipes, and the whole street's hungry.",
       " He looks round. There's only you here.", " He gives you some kneecaps. They used to be a couple.",
       "\nHe does it. A gull falls in the water, and seems relieved."]                                            # narration in the middle of a line
SAID = dict(l.split(' = ') for l in """grounded/air = collector: This is a hijacking! Please remain in your seats, and as fresh as possible. You're all going to market.
grounded/chicken = collector: ...Is there a vegetarian?
grounded/outbid = gary: Two hundred toes! | sedge: And a piano!
grounded/legs = collector: Sold!
grounded/help = elbows: Oh, is it the collection?
grounded/cockpit = nigel: I hate this. I hate this. Which one's UP?
grounded/down = nigel: BRACE! I've always wanted to say that!
grounded/belt = desmond: Is this yours? Is it THAT one? Hee hee hee!
femur/c_arrest = femur: I know. He's behind you. He's been there for an hour. I made him tea. | whole: It's very good tea.
femur/c_win = tibia: Ma'am. Sir. ...Boss.
femur/c_voice = femur: I sound tired.
desmond/d_local = desmond: Somebody LOCAL. Hee hee hee... That's actually good. Bring me three. I don't mind who.
desmond/d_cut = tibia: A cut! | desmond: Hee hee hee! They've sent a knife. It's engraved. It's really lovely. Now! We've got FAMOUS people booking. We need something with a name.
desmond/d_feast = desmond: The whole city's out there. The mayor. The police. The Collectors. Some of the ingredients. Hee hee. I've gone all shaky. What do we give them?
desmond/e_veg = ferris: It doesn't even know my name.
tibia/di_good = molar: A pleasure. You won't see us again. That's the service.
nick/a_inn = constable: Nobody's in three places.
nick/a_gang = constable: That's what a gang would say.
nick/a_pinch = pinch: It was with me. All night. We had our hands in each other's pockets.
oliver/o_end = pawl: Would somebody like to say a few words?
oliver/o_bad = sedge: He's AGREEING!
oliver/o_open = sedge: He was all knees, wasn't he?
collective/y_arm = collective: Which? | lenny: That one. | collective: Not HIM! He's the only one who counts out loud!
vesper/g_one = ferris: Do you like walks?
vesper/g_two = linda: I had a dream about you, but you had his ears.
vesper/g_three = other: Oh. It's you.
vesper/g_row = other: ME?
mrh/h_table = mrsh: You're so STEADY!
mrh/h_drop = mrh: NOT THE EELS!
other/meet = other: You're late. Sorry.
other/court = other: I'll be a witness. I'll wear the good ear. Judge Mandible's at the courthouse. Tell her it's about everything.
other/won = other: Well. It's all yours. I am. What would you like to do with us?
other/living2 = other: Come round for soup.
pawl/y_lost = pawl: I let a fella try an arm. One day, says I. That were nine days ago. He's got fourteen others! He says he can't find which one's mine. I say, it's the one that's waving at me through the window.
dolores/v_ask = dolores: It's my understudy's. Mine went out with a sailor in March. One song, he said. He's been singing it ever since.
palm/p_star = critic: At last! A man with the courage not to.
critic/p_come = critic: Removed them! Tell him I'm already moved.
mikes/m_why = mikel: Tell him it's about the sandwich. | miker: Tell him I KNOW it's about the sandwich.
mikes/m_both = mikel: Tell him I didn't TASTE it. | miker: Tell him neither did I!
mikes/m_one = mikel: One? | miker: One. | mikel: ...How've you been? | miker: Oh, you know. Here.
mikes/m_sorry = mikel: He said that? | miker: He said that?
mikes/m_caught = mikel: I never said that. | miker: He never said that.
linda/k_go = kev: LEFT! My mum's is left!
linda/k_mum = kev: Hello, mum!
linda/k_calm = kev: After.
linda/k_queue = linda: Don't know.
linda/k_split = lenny: I'm getting OUT!
oops/b_hit = docker: You were on MY side.
oops/b_king = docker: Same time next week?
oops/b_back = tony: That's mine. | docker: Sorry, Geoff.
stamp/h_meet = stamp: Trevor. You're late. And you've let yourself go. From the neck down. | trevor: Say the numbers are up. I've got a cramp.
stamp/h_which = stamp: Which numbers?
stamp/h_up = stamp: That's the best meeting we've had since you had arms.
stamp/h_quit = trevor: I WHAT? I do, though. I've wanted to open a little bar.
stamp/l_worse = lenny: There was no horse.
sillage/bottle = sillage: Tuesday. It's for people who are having a Wednesday.
sillage/gift = sillage: Do you know what it's like? I can smell everybody's lunch. I can smell Gary, and there is NOTHING THERE. Take it. I'm going to go and sit near some bins.
florian/truth = florian: She is? So am I! She's as scared as I am! Oh, that's lovely. Take them. Take them both!
mayor/shake = mayor: Put it there!
mayor/got = mayor: And another thing! Drains!
kev/v_keep = kev: Yeah? You reckon? All right. I'll stay meant to look like this.
molar/hello = molar: Good evening! And when did we last see you? This won't hurt.
odds/noev_bill = odds: Not a word. That's a word. That's four, now. Go away.""".split('\n'))          # scenes where several people talk


WITNESS = dict(zip(["The victim, Mr. Crumb", "Constable Dave", "The torso of Mr. Pym", "Sandra, the torso's new head", "The butcher, Mr. Stubb", "Mr. Lumley, all of him", "Mr. Quill, its solicitor",
    "Optimistic Clive", "Mr. Grout, the landlord", "The tenant, Mr. Ogle", "Mr. Teller", "Mr. Nobody", "The Great Bellini", "A talent scout", "The Inspector of Kitchens", "A customer", "A Dentist",
    "Mr. Finch, a head", "A dance teacher", "Two-Finger Tony, for the House", "The Other You"],
    "crumb dave collector linda hogg collective odds clive pawl palm tibia ferris shanks fandango patella moira molar roland vesper tony other".split()))


def every_line():
    """(who, node, text) for conversations, both the old file and the stories."""
    for who, d in json.load(open('data/talk.json')).items():
        for k, v in d['nodes'].items():
            for x in [v['text']] if isinstance(v['text'], str) else v['text']:
                yield who, k, x
    for f in sorted(glob.glob('data/stories/*.txt')):
        who = node = None
        for l in open(f):
            l = l.strip()
            if not l or l.startswith('//'):
                continue
            c, r = l[0], l[1:].strip()
            if c == '#': who = r
            elif c in '?@': who = None
            elif c in '=+': node = r
            elif c not in '^~!>' and who: yield who, node, l.replace('\\n', '\n')


def spoken(who, node, text):
    """[(speaker, words)]"""
    if f'{who}/{node}' in SAID:
        return [tuple(part.split(': ', 1)) for part in SAID[f'{who}/{node}'].split(' | ')]
    for c in CUT:
        text = text.replace(c, '')
    text = re.sub(r'\([^)]*\)', ' ', text)
    if re.search(r'^(LEFT|RIGHT) MIKE:|^MRS?\. H:', text, re.M):
        name = {'LEFT MIKE': 'mikel', 'RIGHT MIKE': 'miker', 'MR. H': 'mrh', 'MRS. H': 'mrsh'}
        return [(name[a], b.strip()) for a, b in re.findall(r'^(LEFT MIKE|RIGHT MIKE|MR\. H|MRS\. H): *(.+)$', text, re.M)]
    if who == 'foot' or f'{who}/{node}' in NARRATED:
        return []
    told = text.strip().startswith('"') or re.search(r'"[,.]? (says|he|she)\b|\b(He|She|They) \w+s\b[^"]*"', text)
    if told and f'{who}/{node}' not in QUOTING:
        text = ' '.join(re.sub(r',$', '.', q) for q in re.findall(r'"([^"]+)"', text))
    text = ' '.join(text.replace('*', '').split())
    return [(who, text)] if re.search('[a-zA-Z]', text) else []


STREET = ['street_old', 'street_lady', 'street_lass', 'street_deep', 'street_light']


def name(who, text):
    return who + '_' + hashlib.md5(text.encode()).hexdigest()[:10]


def script():
    people, out = json.load(open('data/people.json')), {}
    for who, node, text in every_line():
        if who in people and spoken(who, node, text):
            out[name(who, text)] = spoken(who, node, text)
    for who, p in people.items():
        for text in p.get('lines', []) + sum(p.get('barks', {}).values(), []):
            if spoken(who, '', text):
                out[name(who, text)] = spoken(who, '', text)
    talk = json.load(open('data/street_talk.json'))
    for what, lines in talk.items():
        for text in lines:
            for who in ['thought'] if what == 'confessions' else ['gary'] if what.startswith('gary') else STREET:
                out[name(who, text)] = [(who, text)]
    for t in json.load(open('data/trials.json')).values():
        out[name('court', t['charge'])] = [('judge', ' '.join(re.findall(r'"([^"]+)"', t['charge'])))]
        for w in t['witnesses']:
            for l in w['lines']:
                who = WITNESS[w['name']]
                out[name('court', l['text'])] = [(who, ' '.join(re.sub(r'\([^)]*\)', '', l['text']).split()))]
                for k in 'press', 'win':
                    said = ' '.join(re.sub(r',$', '.', q) for q in re.findall(r'"([^"]+)"', l.get(k, '')))
                    if said and (k == 'press' or l[k].startswith('"')):
                        out[name('court', l[k])] = [(who, said)]
    return out


if __name__ == '__main__':
    people = json.load(open('data/people.json'))
    for who, node, text in every_line():
        if who in people and '"' in text:
            print(f'{who}/{node}:', ' // '.join(b for _, b in spoken(who, node, text)))
    s = script()
    print(len(s), 'files,', sum(len(b.split()) for v in s.values() for _, b in v), 'words', file=sys.stderr)
