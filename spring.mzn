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
% - Plot size can grow during the season.
%
% Ignore the following for now:
% - Fertilizer creating gold and silver crops.
% - Plot size.
% - Watering time.
% - Player energy.

int: n_days = 28;
int: wallet_init = 500;
int: cost_parsnip = 20;
int: revenue_parsnip = 35;

% Parsnip.
set of int: DAYS = 1..n_days;
array[DAYS] of var int: planted_parsnips;
array[DAYS] of var int: wallet;
array[DAYS] of var int: expenses;
% Boundaries.
constraint wallet[1] = wallet_init;
constraint forall(i in DAYS)(planted_parsnips[i] >= 0);
constraint forall(i in DAYS)(planted_parsnips[i] <= 20);  % Try to speed up :/
constraint forall(i in DAYS)(wallet[i] >= 0);
constraint forall(i in DAYS)(expenses[i] >= 0);
% Costs.
constraint forall(i in DAYS)(expenses[i] = planted_parsnips[i] * cost_parsnip);
constraint forall(i in DAYS)(expenses[i] <= wallet[i]);
% Propagate expenses to the next day.
constraint forall(i in 2..4)(
  wallet[i] = wallet[i-1] - expenses[i-1]);
% Harvest income.
constraint forall(i in 5..n_days)(
  wallet[i] = wallet[i-1] - expenses[i-1] +
              planted_parsnips[i-4] * revenue_parsnip);

% Fastest solver for this in MiniZinc is "COIN-BC 2.10/1.17 [built-in]".
solve maximize wallet[n_days];

output ["planted_parsnips:expenses:wallet\n"] ++
       [show(planted_parsnips[i]) ++ ":" ++
        show(expenses[i]) ++ ":" ++
        show(wallet[i]) ++ "\t" ++
        if i mod 7 == 0 then "\n" else "" endif
        | i in DAYS ];
