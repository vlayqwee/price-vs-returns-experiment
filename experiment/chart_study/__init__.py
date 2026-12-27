import itertools
from otree.api import *


doc = """
Price lines vs. return bars: randomized A/B experiment testing how chart
format affects return expectations, perceived risk, and trading behavior.
"""


def build_price_path(returns, start_price=100.0):
    prices = [start_price]
    current = start_price
    for r in returns:
        current *= 1 + r / 100
        prices.append(round(current, 2))
    return prices


class C(BaseConstants):
    NAME_IN_URL = 'chart_study'
    PLAYERS_PER_GROUP = None
    NUM_ROUNDS = 1
    TRANSACTION_FEE = 1.00
    MONTHS_RETURN = [f'M{i}' for i in range(1, 13)]
    MONTHS_PRICE = [f'M{i}' for i in range(0, 13)]
    RETURNS = [4.0, -6.5, 3.0, 7.5, -5.0, -8.0, 9.0, -2.5, 6.0, -4.5, 2.5, 3.5]
    PRICES = build_price_path(RETURNS, start_price=100.0)


class Subsession(BaseSubsession):
    pass


class Group(BaseGroup):
    pass


class Player(BasePlayer):
    treatment = models.StringField()
    expected_return = models.FloatField(
        label="1. What do you expect this stock's return to be next month (M13)? Enter a percentage (e.g., 2.5 or -3.0).",
        min=-100,
        max=100,
    )
    perceived_risk = models.IntegerField(
        label='2. How risky does this stock feel to you? (1 = Very low risk, 7 = Very high risk)',
        choices=[1, 2, 3, 4, 5, 6, 7],
        widget=widgets.RadioSelectHorizontal,
    )
    trade_choice = models.StringField(
        label=f'3. Suppose you currently own 1 share worth ${C.PRICES[-1]:.2f} and each trade costs a $1.00 fee. What would you do for next month?',
        choices=[
            ['buy', 'Buy 1 more share ($1.00 fee)'],
            ['hold', 'Hold current position ($0.00 fee)'],
            ['sell', 'Sell current share ($1.00 fee)'],
        ],
        widget=widgets.RadioSelect,
    )


def creating_session(subsession: Subsession):
    treatments = itertools.cycle(['price_line', 'return_bars'])
    for player in subsession.get_players():
        player.treatment = next(treatments)


class Intro(Page):
    pass


class Task(Page):
    form_model = 'player'
    form_fields = ['expected_return', 'perceived_risk', 'trade_choice']

    @staticmethod
    def vars_for_template(player: Player):
        return dict(
            is_price_line=(player.treatment == 'price_line'),
        )

    @staticmethod
    def js_vars(player: Player):
        return dict(
            treatment=player.treatment,
            returns=C.RETURNS,
            prices=C.PRICES,
            months_return=C.MONTHS_RETURN,
            months_price=C.MONTHS_PRICE,
        )


class ThankYou(Page):
    @staticmethod
    def vars_for_template(player: Player):
        return dict(
            treatment_label='Price line chart' if player.treatment == 'price_line' else 'Return bar chart',
        )


page_sequence = [Intro, Task, ThankYou]
