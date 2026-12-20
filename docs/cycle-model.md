# FlowSafe's built-in cycle model

FlowSafe ships a small statistical model of menstrual cycles inside the app
([population_model.dart](../lib/services/predictions/population_model.dart)).
It gives a first, deliberately rough estimate before someone has much
history, then gives way to their own logs.

Its numbers are **assumptions informed by published research**, not values
fitted to raw data, and its accuracy has **not been validated**. The app
describes it in those terms.

## Privacy

- The model is compiled into the app. It never downloads updates and never
  uploads anything.
- It reads the person's logs in memory, on the device, when an estimate is
  shown. It adds no tables, files or settings and keeps no copies.
- Each phone runs the same fixed numbers; nothing about the person changes
  the model.

## How it works

A two-level (hierarchical) normal model:

- each person's typical cycle length varies between people around a mean `m`
  with standard deviation `τ`;
- one person's cycles vary around their own typical length with standard
  deviation `σ`.

| Situation | What FlowSafe shows |
| --- | --- |
| No period logged | No estimate. Nothing is invented. |
| One period logged | `PopulationEstimate`: last start + `m`, ± `ceil(1.2816 · √(τ² + σ²))` = ±7 days. Always labelled "based on typical cycles, not yours yet". |
| 1–2 cycles | Window centred on the personal median blended with `m`. Personal weight is `(n/σ²) / (1/τ² + n/σ²)`: 64% after one cycle, 78% after two. The explanation shows the blended centre. |
| 3+ cycles | Personal history only (rules in [prediction_service.dart](../lib/services/predictions/prediction_service.dart)). |

A window never starts earlier than 10 days after the last period start.
While blending, the window is widened to reach the person's own median, so
one unusual cycle is never hidden behind a typical-looking range.

The app labels windows "Very rough", "Rough" or "Steadier estimate". This is
a heuristic from the number of cycles and how far they are from the median.
A cycle outside the window rules out "Steadier". It is not a measured
accuracy.
Entries dated in the future are ignored.

## Parameters (version 1, December 2026)

| Parameter | Value | Basis and caveats |
| --- | --- | --- |
| `m` | 29 days | Bull et al. 2019: mean 29.3 days across 612,613 **ovulatory** cycles from 124,648 users of one app. Li et al. 2023: mean 28.7 days (SD 6.1, right-skewed) across 165,668 selected cycles from 12,608 participants. Fehring et al. 2006: mean 28.9 days (SD 3.4) in 141 healthy, regularly cycling participants. |
| `σ` | 3 days | **Assumption.** A 2024 prospective cohort reported a median within-woman *variance* of 3.1 for cycle length in its population. That study's units and definitions don't establish a 3-day standard deviation. FlowSafe uses 3 days as a deliberately wide working value. |
| `τ` | 4 days | **Assumption**, chosen so the total SD (5 days) sits between Fehring's 3.4 (regular cycles) and Li's 6.1 (all selected cycles). It is not independently established by these studies. |

### Coverage is unvalidated

If the model's assumptions held, ±7 days around 29 would contain about 84%
of next cycle lengths across the whole population, averaged over everyone
(`2·Φ(7/5) − 1 ≈ 0.84`). That is not the chance for any one person: under
the same model, someone whose own typical length is far from 29 is covered
much less often. Real cycle lengths
are right-skewed and vary by age, body weight and health. FlowSafe has
**not** measured how often its windows actually contain the next period, so
the app never states a coverage percentage.

### One offline check on public data

`tool/model/validate_on_csv_test.dart` replays one public dataset: 3,324
cycles of 581 women using the Creighton Model in the USA and Canada, 1990-2013
(Stanford and Najmabadi, University of Utah, doi:10.7278/S50d-4gxs-s4hj,
CC BY-NC 3.0). The file is not in this repository and nothing from it ships
in the app; the script reads a local copy. For each person, each period start
is predicted only from their earlier starts (gaps over 60 days skipped).

Result (2,617 predictions, December 2026): the estimated window contained the
next start 84% of the time overall (86% with no cycle yet, 80% with 1-2, 87%
with 3-4, 84% with 5 or more). Mean window width was about 14 days. The
windows are shown as ranges and not as a percentage, and these women were
selected: all volunteered for a fertility-awareness programme, and all were
regular enough to be eligible, so this is **not** evidence for people with
irregular cycles, teenagers, PCOS, perimenopause or hormonal contraception.
It is one check, not a clinical validation, and the app still states no
accuracy figure.

### Why there is no downloaded or neural model

A search for a ready-made open cycle-prediction model found only unvalidated
hobby models (for example a small LSTM on Hugging Face with no published
accuracy) and papers without released weights. The strongest published work,
Li et al. 2021 (a hierarchical model trained on Clue data), is the same kind of
model FlowSafe already uses: a population prior that gives way to a person's
own history. A neural network would add size and opacity and, with the handful
of cycles most people have, would not beat this. If a validated, permissively
licensed model appears, it can be dropped in behind `PopulationCycleModel` and
checked with `tool/model/validate_on_csv_test.dart` first.

## Cycle notes

[cycle_notes_service.dart](../lib/services/predictions/cycle_notes_service.dart)
uses cycles that ended in the past year (at most the last 6, and at least
3), and checks **each cycle**, not just the middle value:

- any cycle shorter than 24 or longer than 38 days is reported with how many
  and the extreme value;
- a spread of more than 9 days (beyond FIGO's limit for every age from 18 to 45) is
  reported, with a reminder that a missed log can make cycles look longer;
- a period start less than 10 days after the previous one isn't counted as
  a cycle, but it is reported (FlowSafe can't tell a new period from a gap
  in logging) and it rules out reassurance;
- a reassuring note appears only if every cycle is 24–38 days **and** the
  spread is 7 days or less (FIGO's strictest limit, ages 26–41, so within
  the limits it gives for ages 18–45). Otherwise the notes state only the
  numbers.

Notes never diagnose. FlowSafe doesn't ask for age and only knows the days
someone logged. FIGO's own assessment uses age-specific limits and roughly
six months of history. FlowSafe gives no notes about period duration,
because gaps in logging make it unreliable.

## Limits

- The underlying studies mostly come from app users in the US and Europe.
  They are not a random sample of everyone who menstruates.
- Age, hormonal contraception, pregnancy, breastfeeding and conditions such
  as PCOS all change cycles. The model knows none of them.
- The model estimates when a period may start. It does not estimate fertility
  or ovulation, and must not be used for contraception.

## Where the prior fits poorly (maintainer literature review, December 2026)

The 29-day centre is a defensible provisional baseline for adults with
spontaneous, fairly regular cycles, strongest around ages 25-39. The 4-day
and 3-day spreads are assumptions that these studies do not establish, and
within-person variation is larger in several groups:

| Group | Evidence | Fit |
| --- | --- | --- |
| First 1-3 years after the first period | WHO 1986 diaries (first cycle median 34; 38% over 40 days); Italian schools survey, 2014 (21-35 day cycles in 71% in year 1, 82% in year 2); 2018 systematic review (study means 32-61 days in year 1) | Centre too early, window too narrow |
| PCOS | Apple Women's Health Study (mean 31-36 days; within-person SD 8-11 days, against 6-7 in the comparison group) | Centre too early, spread much too small |
| Perimenopause | TREMIN and SWAN cohorts: cycles lengthen and vary more as menopause nears | Prior not stationary; older cycles mislead |
| Postpartum and breastfeeding | Median return of periods 14-42 weeks depending on feeding; first resumed cycles about 36 days | Prior not applicable |
| Hormonal contraception, and shortly after stopping | Method-dependent bleeding; cycles about 3.5 days longer after stopping the pill | Prior not applicable |
| BMI | Differences of about 1.5 days at BMI 40 or more (Apple); small elsewhere | No adjustment; BMI is not collected |

Overall SDs differ by study (5.2 days in Bull, 6.1 in Li) and Bull's average
individual SD is 2.6 days, but the Apple comparison group's within-person SD
exceeds 6 days, so no pair of SDs is validated. All of these studies are of
app users or selected volunteers, not random samples.

Decisions: the numbers stay as they are until coverage is measured; the app
shows an always-available "When estimates may be less reliable" note (no
questions are asked, nothing is stored); the "How it has done for you" card
shows each person's own hit rate; and no BMI note is added, because it would
add little predictive value.

## Future work

- Repeat the coverage check on a dataset that includes irregular cycles and
  other age groups, before quoting any accuracy.
- Refit `σ` and `τ` from such a dataset, if one with a clear redistribution
  licence is chosen.

## Sources

- Bull JR et al. Real-world menstrual cycle characteristics of more than
  600,000 menstrual cycles. *npj Digital Medicine* 2019;2:83.
  <https://pubmed.ncbi.nlm.nih.gov/31482137/>
- Li H et al. Menstrual cycle length variation by demographic characteristics
  from the Apple Women's Health Study. *npj Digital Medicine* 2023.
  <https://www.nature.com/articles/s41746-023-00848-1>
- Fehring RJ, Schneider M, Raviele K. Variability in the phases of the
  menstrual cycle. *JOGNN* 2006;35(3):376–384.
  <https://pubmed.ncbi.nlm.nih.gov/16700687/>
- Munro MG et al. The two FIGO systems for normal and abnormal uterine
  bleeding symptoms (2018 revision). *Int J Gynaecol Obstet*
  2018;143:393–408. Age-specific thresholds:
  <https://pmc.ncbi.nlm.nih.gov/articles/PMC9527465/>
- Prospective one-year cohort of within- and between-woman variation.
  *Human Reproduction* 2024;39(11):2565.
  <https://pmc.ncbi.nlm.nih.gov/articles/PMC11532606/>
