# Bottom status line styled like tmux's: " <workspace> <path>" on the left
# with the workspace in bold (herdr-tab-status sets the window title to that),
# " %a %d %b %H:%M " on the right, theme foreground on the plain background.
# Other kitty tabs are not drawn.
from datetime import datetime

from kitty.boss import get_boss
from kitty.fast_data_types import Screen, add_timer
from kitty.tab_bar import DrawData, ExtraData, TabBarData, as_rgb
from kitty.utils import color_as_int

clock_timer = None


def redraw_clock(_timer_id: int) -> None:
    tm = get_boss().active_tab_manager
    if tm is not None:
        tm.mark_tab_bar_dirty()


def draw_tab(
    draw_data: DrawData,
    screen: Screen,
    tab: TabBarData,
    before: int,
    max_title_length: int,
    index: int,
    is_last: bool,
    extra_data: ExtraData,
) -> int:
    global clock_timer
    if clock_timer is None:
        clock_timer = add_timer(redraw_clock, 5.0, True)

    screen.cursor.bg = as_rgb(color_as_int(draw_data.default_bg))
    screen.cursor.fg = as_rgb(color_as_int(draw_data.active_fg))
    if tab.is_active:
        head, _, rest = tab.title.partition(" ")
        screen.draw(" ")
        screen.cursor.bold = True
        # screen.draw(head)
        screen.cursor.bold = False
        if rest:
            screen.draw(f" {rest}")
        screen.draw(" ")

    if is_last:
        clock = datetime.now().strftime(" %a %d %b %H:%M ")
        if screen.cursor.x + len(clock) < screen.columns:
            screen.cursor.x = screen.columns - len(clock)
            screen.draw(clock)
    return screen.cursor.x
