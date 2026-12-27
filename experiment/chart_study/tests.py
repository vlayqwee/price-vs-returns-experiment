import random
from otree.api import Bot
from . import *


RNG = random.Random(42)


class PlayerBot(Bot):
    def play_round(self):
        assert self.player.treatment in ('price_line', 'return_bars')
        yield Intro

        # Neutral synthetic responses purely to test data export and R code
        expected_return = round(RNG.uniform(-3.0, 5.0), 1)
        perceived_risk = RNG.randint(1, 7)
        trade_choice = RNG.choice(['buy', 'hold', 'sell'])

        yield Task, dict(
            expected_return=expected_return,
            perceived_risk=perceived_risk,
            trade_choice=trade_choice,
        )
