% Spring season crops:
%
% | Plant       | Buy | Sell | Days | Regrow |
% |-------------+-----+------+------+--------|
% | Blue Jazz   |  30 |   50 |    7 |        |
% | Cauliflower |  80 |  175 |   12 |        |
% | Green Bean  |  60 |   40 |   10 |      3 |
% | Kale        |  70 |  110 |    6 |        |
% | Parsnip     |  20 |   35 |    4 |        |
% | Potato      |  50 |   80 |    6 |        |
% | Rhubarb     | 100 |  220 |   13 |        |
% | Strawberry  | 100 |  120 |    8 |      4 |
% | Tulip       |  20 |   30 |    6 |        |
%
% Model the following:
% - 28 days per season.
% - Maximum available money; start with 500 in the spring.
% - Seed cost and replanting time.
% - Maximum number of seeds that can be purchased from the seed store.
% - Plot size can grow during the season.
%
% Ignore the following for now:
% - Fertilizer creating gold and silver crops.
% - Plot size.
% - Watering time.
% - Player energy.
% - Days of the week when the seed store is closed.

% Data.
int: n_days = 28;
float: wallet_init = 500.0;
int: seeds_max = 20;
set of int: DAYS = 1..n_days;
enum CROPS = { blue_jazz, cauliflower, green_bean, kale, parsnip, potato,
               rhubarb,   strawberry,  tulip};
array[CROPS] of string: crop_initials = ["ja", "cf", "gb", "kl", "ps", "po",
                                         "ru", "st", "tu"];
array[CROPS] of float: cost_seeds  = [30,  80, 60,  70, 20, 50, 100, 100, 20];
array[CROPS] of float: revenue     = [50, 175, 40, 110, 35, 80, 220, 120, 30];
array[CROPS] of int: days_grow   = [7, 12, 10, 6, 4, 6, 13, 8, 6];
array[CROPS] of int: days_regrow = [0,  0,  3, 0, 0, 0,  0, 4, 0];

% Model variables.
array[DAYS, CROPS] of var 0..seeds_max: planted;
array[DAYS, CROPS] of var int: harvest;
array[DAYS, CROPS] of var float: wallet_crop;
array[DAYS] of var float: wallet;
array[DAYS, CROPS] of var float: expenses_crop;
array[DAYS] of var float: expenses;
% Model variable dimension reduction.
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

output ["day | wallet   | expenses | plant                      | " ++
        "harvest\n"] ++
       ["    |          |          | " ++
       join(" ", [crop_initials[c] | c in CROPS]) ++ " | " ++
       join(" ", [crop_initials[c] | c in CROPS]) ++ "\n"] ++
       [join("\n",
             [join(" | ",
                   [show_int(3, i),
                    show_float(8, 0, wallet[i]),
                    show_float(8, 0, expenses[i]),
                    join(" ",  [show_int(2, planted[i, c]) | c in CROPS]),
                    join(" ",  [show_int(2, harvest[i, c]) | c in CROPS])])
              | i in DAYS])];
