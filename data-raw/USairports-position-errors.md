# USairports: fixing the `Position` vertex attribute


## Summary

**Why the positions were wrong**

- `Position` was built in 2011 by scraping armcode.com, then airnav.com,
  then typing some positions in by hand.
- AirNav looks airports up by **FAA code**, but the data uses IATA/BTS
  codes. When the two differ, the airport got another airport’s
  position. For example, BVU (Beluga, AK) got Boulder City’s position,
  and PTD (Port Alexander, AK) got Potsdam’s.
- KTN’s position was a scraping error (`"MIAMI"`).

**What we did**

- Snapshotted the vertex data in `inst/files/airports.csv`, so changes
  can be reviewed with `git diff`.
- Added `data-raw/USairports-download.R`:
  - It downloads the BTS airport coordinates table (archived at the
    National Transportation Library), which uses the **same airport
    codes as the flight data**.
  - It downloads the BTS T-100 domestic segment file for 2010 and checks
    the existing edges against it: 99.3% match exactly. The rest are
    foreign carriers, which aren’t in that file. The edges stay as they
    are.
  - If a server refuses the scripted download, it prints the link and
    where to save the file.
- Rewrote the US airports section of `inst/getdata.R`. The scraping code
  is gone. It now keeps a current position if it’s within 5 miles of the
  BTS position (smaller differences are just different reference points)
  and uses the BTS position otherwise.
- Added the missing leading zeros to longitudes (e.g. `W732805` becomes
  `W0732805`).
- Updated the `@source` documentation.

**Result**

21 positions changed; edges, names and `City` are unchanged.

- Every airport in the issue now has a correct position (see the next
  section).
- It also fixes errors the issue didn’t list: A23, A27 and A29 (400–670
  miles off), and SYB, KCQ, KCG, KNK and KGK (5–18 miles off).
- Each edge’s recorded `Distance` was compared with the distance
  computed from the positions. Edges that don’t fit went from 89 before
  to 1 after, out of 23473.

**Open question:** HKB is “Healy River” (Healy, AK) in BTS, which agrees
with the current position, but the flight data calls it “Healy Lake, AK”
and its distances fit Healy Lake. Left unchanged.

## The issue, point by point

Each quote below is a sentence from the issue. “Before” is the snapshot
taken before the fix; “after” is the current data.

> There are several errors in the vertex attribute **Position** in the
> USairports data.

All positions changed by the fix:

| vertex | name | City | Position before | Position after | moved (miles) |
|---:|:---|:---|:---|:---|:---|
| 644 | SPB | Charlotte Amalie, VI | N454616 W1225143 | N182019 W0645627 | 3783 |
| 415 | FVX | Grace Harbor, AK | N372127 W782616 | N545500 W1325500 | 2789 |
| 182 | PTD | Port Alexander, AK | N444036 W745654 | N561450 W1343847 | 2652 |
| 448 | BVU | Beluga, AK | N355651 W1145140 | N611023 W1510235 | 2347 |
| 660 | RCE | Roche Harbor, WA | N352917 W974925 | N483644 W1230819 | 1572 |
| 383 | A23 | Bradley Lake, AK | N565311 W1340930 | N594634 W1515749 | 674 |
| 231 | A29 | Kiluda Bay, AK | N570308 W1352046 | N571923 W1530858 | 665 |
| 265 | A27 | Pogo Mines, AK | N592603 W1514228 | N642624 W1445611 | 409 |
| 246 | SYB | Seal Bay, AK | N581000 W1523000 | N582300 W1521400 | 18 |
| 433 | KCQ | Chignik, AK | N561841 W1582224 | N561521 W1584624 | 16 |
| 431 | KCG | Chignik Fisheries, AK | N561904 W1583526 | N561844 W1582219 | 8 |
| 435 | KNK | Kokhanok, AK | N592559 W1545827 | N592600 W1544809 | 6 |
| 392 | KGK | Koliganek, AK | N594336 W1571533 | N594800 W1571400 | 5 |
| 685 | AFK | Nebraska, NE | N403620 W955204 | N403620 W0955204 | 0 |
| 150 | BKG | Branson, MO | N363155 W931202 | N363155 W0931202 | 0 |
| 747 | CPX | Culebra, PR | N181848 W651816 | N181848 W0651816 | 0 |
| 480 | ECP | Panama City, FL | N302130 W854744 | N302130 W0854744 | 0 |
| 663 | JQF | Cabarrus, NC | N352316 W804233 | N352316 W0804233 | 0 |
| 132 | PBG | Plattsburgh, NY | N443903 W732805 | N443903 W0732805 | 0 |
| 646 | VQS | Vieques, PR | N180805 W652937 | N180805 W0652937 | 0 |
| 375 | KTN | Ketchikan, AK | MIAMI | N552130 W1314300 | (was unreadable) |

### 1. KTN

> 1\. Vertex 375 (KTN) - the Position says “MIAMI” instead of the WGS
> coordinates.

Vertex 375 is KTN. Before: MIAMI. After: N552130 W1314300.

> It should be “N552115 W1314240”

The new position comes from BTS. It is 0.4 miles from the position
proposed in the issue, which is the same airport.

| vertex | name | City          | Position before | Position after   | moved (miles)    |
|-------:|:-----|:--------------|:----------------|:-----------------|:-----------------|
|    375 | KTN  | Ketchikan, AK | MIAMI           | N552130 W1314300 | (was unreadable) |

![](USairports-position-errors_files/figure-commonmark/ktn-1.png)

### 2. IATA vs FAA LID confusion

> 2\. Several vertices have incorrect Positions because of a confusion
> between IATA three letter codes and FAA LID three letter codes.

Confirmed: the old script looked these airports up on airnav.com, which
uses FAA codes. The BTS coordinates use the same codes as the flight
data, so the confusion can’t happen any more.

> Frequently, but not always, these are the same.

When the codes are the same, the old position was right and has been
kept (all positions within 5 miles of BTS are kept).

#### 2.a BVU and BLD

> 2.a. Both vertices 448 (BVU - Boulder City, Nevada) and 575 (BLD -
> Beluga, Alaska) have the same position attribute, “N355651 W1145140”.

Note: in the data, the cities are the other way round. Vertex 448 is BVU
= Beluga, AK and vertex 575 is BLD = Boulder City, NV, which matches
their IATA codes. Before the fix both had “N355651 W1145140”. After the
fix they have different positions:

| vertex | name | City             | Position before  | Position after   | moved (miles) |
|-------:|:-----|:-----------------|:-----------------|:-----------------|--------------:|
|    448 | BVU  | Beluga, AK       | N355651 W1145140 | N611023 W1510235 |          2347 |
|    575 | BLD  | Boulder City, NV | N355651 W1145140 | N355651 W1145140 |             0 |

> That is the correct Position for BVU, but BLD should be “N611023
> W1510243”.

With the cities the right way round: “N355651 W1145140” is correct for
BLD (Boulder City) and is unchanged. Beluga (BVU) now has N611023
W1510235, 0.1 miles from the position proposed in the issue.

> The FAA LID for Boulder City is BLD, which probably led to the
> confusion.

BVU is Boulder City’s FAA LID, and BVU is Beluga’s IATA code. Looking up
“BVU” on AirNav therefore returned Boulder City.

> The neighbors of the BLD vertex are all in Alaska.

The neighbours of BVU (Beluga) are in: AK (2). The neighbours of BLD
(Boulder City) are in: AZ (3), CA (1), NV (1).

![](USairports-position-errors_files/figure-commonmark/bvu-map-1.png)

#### 2.b PTD

> 2.b. Vertex 182 (PTD).

Vertex 182 is PTD.

> The City is “Port Alexander, AK” but the Position given is for the
> Potsdam Municipal Airport in New York State.

Before: N444036 W745654 (New York). After: N561450 W1343847, 2652 miles
away.

> Note that the IATA code for the Port Alexander Seaplane Base is PTD.

> PTD is the FAA LID for Potsdam, but Potsdam has no IATA code assigned.

This is the same AirNav lookup problem as in 2.a.

> All neighbors to this vertex are in Alaska.

Neighbours are in: AK (1).

> The correct Position for PTD is “N561449 W1343853”.

After the fix, PTD is 0.1 miles from that position.

| vertex | name | City               | Position before | Position after   | moved (miles) |
|-------:|:-----|:-------------------|:----------------|:-----------------|--------------:|
|    182 | PTD  | Port Alexander, AK | N444036 W745654 | N561450 W1343847 |          2652 |

![](USairports-position-errors_files/figure-commonmark/ptd-1.png)

#### 2.c SPB

> 2.c. Vertex 644 (SPB) The City is “Charlotte Amalie, VI” but the
> position given is for the Scappoose Industrial Airpark in Oregon.

Vertex 644 is SPB. Before: N454616 W1225143 (Oregon). After: N182019
W0645627, 3783 miles away.

> Note that the IATA code for Charlotte Amalie, VI is SPB.

> SPB is the FAA LID for Scappoose, but Scappoose has no IATA code
> assigned.

This is the same AirNav lookup problem as in 2.a.

> All neighbors to this vertex are in the Virgin Islands.

Neighbours are in: VI (1).

> The correct Position for SPB is “N182019 W0645627”.

After the fix, SPB is 0 miles from that position.

| vertex | name | City | Position before | Position after | moved (miles) |
|---:|:---|:---|:---|:---|---:|
| 644 | SPB | Charlotte Amalie, VI | N454616 W1225143 | N182019 W0645627 | 3783 |

![](USairports-position-errors_files/figure-commonmark/spb-1.png)

### 3. Less clear cases

> 3\. Two other vertices have problems with the Position attribute, but
> in these cases, it is less clear what the right answer should be.

The BTS coordinates table settles both cases: it knows both codes and
places each one where its neighbours are.

#### 3.a RCE

> 3.a Vertex 660 (RCE).

Vertex 660 is RCE.

> The City is “Roche Harbor, WA” but the position given is for the
> Clarence E. Page Municipal Airport in Oklahoma City.

Before: N352917 W974925 (Oklahoma). After: N483644 W1230819, 1572 miles
away.

> Neither Roche Harbor nor Oklahoma City have an IATA code.

> RCE is the FAA LID for Oklahoma City.

RCE is the code BTS uses for Roche Harbor Airport, so it’s the right
code for the flight data. AirNav read it as an FAA code and returned the
Oklahoma City airport.

> All neighbors to this vertex are in Washington State.

Neighbours are in: WA (5).

> It appears that this node is really referring to Roche Harbor in which
> case the Position should be “N483644 W1230819” BUT the vertex name
> should NOT be RCE and there is no obvious choice for the name.

After the fix, RCE is 0 miles from that position. The name stays RCE,
because that’s the BTS code used by the flight data that the edges come
from.

> One possibility would be the FAA LID which is “WA09”.

Not needed: renaming would make the vertex differ from the BTS flight
data.

| vertex | name | City             | Position before | Position after   | moved (miles) |
|-------:|:-----|:-----------------|:----------------|:-----------------|--------------:|
|    660 | RCE  | Roche Harbor, WA | N352917 W974925 | N483644 W1230819 |          1572 |

![](USairports-position-errors_files/figure-commonmark/rce-1.png)

#### 3.b FVX

> 3.b Vertex 415 (FVX).

Vertex 415 is FVX.

> The City is “Grace Harbor, AK” but the position given is for Farmville
> Regional Airport in Virginia.

Before: N372127 W782616 (Virginia). After: N545500 W1325500, 2789 miles
away.

> FVX is the FAA LID for Farmville, which has no IATA code.

FVX is the code BTS uses for “Grace Harbor Airport”. AirNav read it as
an FAA code and returned Farmville.

> As far as I can tell, there is no such place as Grace Harbor, AK.

> (There is a Grace Harbor Baptist Church in Sitka.)

BTS lists “Grace Harbor Airport” (Grace Harbor, AK) under FVX since
1997. Its position is only given to the nearest minute, so it is
approximate, but it is in southeast Alaska, next to the neighbours.

> However, all of the neighbors of this vertex are in Alaska, so it
> seems unlikely to be a regional airport in Virginia.

Neighbours are in: AK (2).

> I do not see a good way to handle this other than to simply discard
> the vertex.

Not needed: the vertex now has the BTS position and is kept.

| vertex | name | City             | Position before | Position after   | moved (miles) |
|-------:|:-----|:-----------------|:----------------|:-----------------|--------------:|
|    415 | FVX  | Grace Harbor, AK | N372127 W782616 | N545500 W1325500 |          2789 |

![](USairports-position-errors_files/figure-commonmark/fvx-1.png)

## Check: recorded `Distance` vs positions

Each edge has a recorded `Distance` (miles) from the flight data, which
doesn’t depend on `Position`. An edge “doesn’t fit” when the distance
computed from the two airports’ positions differs from it by more than
50% and more than 50 miles, or when a position can’t be read.

|        | edges that don’t fit | out of |
|:-------|---------------------:|-------:|
| before |                   89 |  23473 |
| after  |                    1 |  23473 |

Edges that still don’t fit after the fix:

| from | to  | Distance | computed |
|:-----|:----|---------:|---------:|
| HKB  | TKJ |       71 |      187 |

This is the HKB question from the summary: BTS and the current position
say Healy (Healy River airport), while the flight data says “Healy Lake,
AK” and the recorded distances fit Healy Lake.
