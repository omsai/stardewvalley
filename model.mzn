% Models the following:
% - 28 days per season.
% - Maximum available money.
% - Seed cost and replanting time.
% - Maximum number of seeds that can be purchased from the seed store.
% - Plot size can grow during the season.
%
% Ignores the following for now:
% - Fertilizer creating gold and silver crops.
% - Plot size.
% - Watering time.
% - Player energy.
% - Days of the week when the seed store is closed.

% Data.
int: n_days;
float: wallet_init;
int: seeds_max;
enum CROPS;
array[CROPS] of string: crop_initials;
array[CROPS] of float: cost_seeds;
array[CROPS] of float: revenue;
array[CROPS] of int: days_grow;
array[CROPS] of int: days_regrow;
array[CROPS] of float: seeds_init;

% Variables.
set of int: DAYS = 1..n_days;
array[DAYS, CROPS] of var 0..seeds_max: planted;
array[DAYS, CROPS] of var int: harvest;
array[DAYS, CROPS] of var float: wallet_crop;
array[DAYS] of var float: wallet;
array[DAYS, CROPS] of var float: expenses_crop;
array[DAYS] of var float: expenses;
% Variable dimensional reduction.
constraint
  forall(i in DAYS)(
    wallet[i] = sum([wallet_crop[i, c] | c in CROPS]));
constraint
  forall(i in DAYS)(
    expenses[i] = sum([expenses_crop[i, c] | c in CROPS]));
constraint
  forall(c in CROPS)(
    forall(i in (days_grow[c] + 1)..n_days)(
      if days_regrow[c] != 0 then
        harvest[i, c] = sum(
          [if (j - (i - days_grow[c])) mod days_regrow[c] == 0 then
             %trace("\(c),i=\(i),j=\(j)\n",
             planted[j, c]
             %)
           else
             0
           endif
           | j in 1..(i - days_grow[c])])
      else
        harvest[i, c] = planted[i - days_grow[c], c]
      endif));
constraint
  forall(c in CROPS)(
    forall(i in 1..days_grow[c])(
      harvest[i, c] = 0));

% Boundaries required.
constraint wallet[1] = wallet_init;
constraint forall(i in DAYS)(wallet[i] >= 0.0);
constraint forall(i in DAYS)(expenses[i] >= 0.0);
constraint forall(i in DAYS)(forall(c in CROPS)(harvest[i, c] >= 0));
% Boundaries to speed up computation.
constraint forall(i in DAYS)(forall(c in CROPS)(wallet_crop[i, c] >= 0.0));
constraint forall(i in DAYS)(forall(c in CROPS)(expenses_crop[i, c] >= 0.0));
constraint forall(c in CROPS)(planted[1, c] >= seeds_init[c]);

% Costs.
constraint
  forall(i in DAYS)(
    forall(c in CROPS)(
      expenses_crop[i, c] = planted[i, c] * cost_seeds[c]));
constraint
  forall(i in DAYS)(
    expenses[i] = sum([expenses_crop[i, c] | c in CROPS]));
constraint
  forall(c in CROPS)(
    forall(i in (n_days + 1 - days_grow[c])..n_days)(
      planted[i, c] = 0));
constraint
  forall(i in DAYS)(
    expenses[i] <= wallet[i]);

% Income.
constraint
  forall(i in 2..n_days)(
    forall(c in CROPS)(
      wallet_crop[i, c] =
        % Propagate expenses to the next day.
        wallet_crop[i-1, c] - expenses_crop[i-1, c] +
        % Income from initial harvest and regrowth.
        harvest[i, c] * revenue[c]));
constraint
  forall(i in DAYS)(
    forall(c in CROPS)(
      wallet[i] = sum([wallet_crop[i, c] | c in CROPS])));

% Fastest solver for this in MiniZinc is "COIN-BC 2.10/1.17 [built-in]".
solve maximize wallet[n_days];

output
  ["day | wallet   | expenses | " ++
   "plant" ++   join("", [" " | c in 1..(length(CROPS) * 4 - 5)]) ++
   "| harvest\n"] ++
  ["    |          |          |  " ++
  join("  ", [crop_initials[c] | c in CROPS]) ++ " |  " ++
  join("  ", [crop_initials[c] | c in CROPS]) ++ "\n"] ++
  [join("\n",
        [join(" | ",
              [show_int(3, i),
               show_float(8, 0, wallet[i]),
               show_float(8, 0, expenses[i]),
               join(" ",  [show_int(3, planted[i, c]) | c in CROPS]),
               join(" ",  [show_int(3, harvest[i, c]) | c in CROPS])])
         | i in DAYS])];
