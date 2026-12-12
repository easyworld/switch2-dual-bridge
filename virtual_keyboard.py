"""Clickable US ANSI keyboard. Positions and sizes are in key units."""
import tkinter as tk
from tkinter import ttk


def keyboard_layout():
    def row(x, y, *keys):
        for label, code, *size in keys:
            width, height = (size + [1, 1])[:2]
            yield label, code, x, y, width, height
            x += width

    def letters(chars):
        return [(char, ord(char) - ord('A') + 4) for char in chars]

    yield from row(0, 0, ('Esc', 0x29))
    for start, x in ((1, 2), (5, 6.5), (9, 11)):
        yield from row(x, 0, *((f'F{i}', 0x39+i) for i in range(start, start+4)))

    numbers = [(shift+'\n'+base, code) for code, base, shift in
               zip(range(0x1e, 0x28), '1234567890', '!@#$%^&*()')]
    yield from row(0, 1.4, ('~\n`', 0x35), *numbers, ('_\n-', 0x2d),
                   ('+\n=', 0x2e), ('Backspace', 0x2a, 2))
    yield from row(0, 2.4, ('Tab', 0x2b, 1.5), *letters('QWERTYUIOP'),
                   ('{\n[', 0x2f), ('}\n]', 0x30), ('|\n\\', 0x31, 1.5))
    yield from row(0, 3.4, ('Caps Lock', 0x39, 1.75), *letters('ASDFGHJKL'),
                   (':\n;', 0x33), ('"\n\'', 0x34), ('Enter', 0x28, 2.25))
    yield from row(0, 4.4, ('Shift', 0xe1, 2.25), *letters('ZXCVBNM'),
                   ('<\n,', 0x36), ('>\n.', 0x37), ('?\n/', 0x38), ('Shift', 0xe5, 2.75))
    yield from row(0, 5.4, ('Ctrl', 0xe0, 1.25), ('Win', 0xe3, 1.25), ('Alt', 0xe2, 1.25),
                   ('Space', 0x2c, 6.25), ('Alt', 0xe6, 1.25), ('Win', 0xe7, 1.25),
                   ('Menu', 0x65, 1.25), ('Ctrl', 0xe4, 1.25))

    yield from row(15.4, 0, ('PrtSc', 0x46), ('Scroll\nLock', 0x47), ('Pause', 0x48))
    yield from row(15.4, 1.4, ('Ins', 0x49), ('Home', 0x4a), ('PgUp', 0x4b))
    yield from row(15.4, 2.4, ('Del', 0x4c), ('End', 0x4d), ('PgDn', 0x4e))
    yield from row(16.4, 4.4, ('↑', 0x52))
    yield from row(15.4, 5.4, ('←', 0x50), ('↓', 0x51), ('→', 0x4f))

    yield from row(18.8, 1.4, ('Num\nLock', 0x53), ('/', 0x54), ('*', 0x55), ('-', 0x56))
    yield from row(18.8, 2.4, ('7', 0x5f), ('8', 0x60), ('9', 0x61), ('+', 0x57, 1, 2))
    yield from row(18.8, 3.4, ('4', 0x5c), ('5', 0x5d), ('6', 0x5e))
    yield from row(18.8, 4.4, ('1', 0x59), ('2', 0x5a), ('3', 0x5b), ('Enter', 0x58, 1, 2))
    yield from row(18.8, 5.4, ('0', 0x62, 2), ('.', 0x63))


class VirtualKeyboard(tk.Toplevel):
    def __init__(self, parent, send, stop, status):
        super().__init__(parent)
        self.title('标准 104 键键盘 · US')
        self.transient(parent)
        self.bind('<Escape>', lambda event: stop())
        self.send = send
        self.modifiers = 0
        self.available = None
        self.buttons = {}
        panel = ttk.Frame(self, padding=10)
        panel.pack(fill='both', expand=True)
        ttk.Label(panel, text='点击按键直接发送到主机。可先选 Ctrl、Shift、Alt 或 Win，再点目标键。再次点击可取消选择。').pack(anchor='w')
        width = min(1120, self.winfo_screenwidth() - 60)
        board = ttk.Frame(panel, width=width, height=320)
        board.pack(fill='both', expand=True, pady=8)
        self.minsize(min(width+20, 900), 335)
        for label, code, x, y, w, h in keyboard_layout():
            button = tk.Button(board, text=label, font=('Segoe UI', -12),
                               borderwidth=1, padx=0, pady=0,
                               command=lambda key=code: self.press(key))
            button.place(relx=x/22.8, rely=y/6.4, relwidth=w/22.8, relheight=h/6.4,
                         width=-3, height=-3)
            self.buttons[code] = button
        self.default_bg = self.buttons[0xe0].cget('background')
        ttk.Label(panel, textvariable=status, width=1).pack(fill='x')

    def set_available(self, available):
        if self.available == available:
            return
        self.available = available
        if not available:
            self.clear_modifiers()
        for button in self.buttons.values():
            button.configure(state='normal' if available else 'disabled')

    def clear_modifiers(self):
        self.modifiers = 0
        for code in range(0xe0, 0xe8):
            self.buttons[code].configure(relief='raised', background=self.default_bg)

    def press(self, code):
        if code >= 0xe0:
            bit = 1 << (code - 0xe0)
            self.modifiers ^= bit
            selected = self.modifiers & bit
            self.buttons[code].configure(relief='sunken' if selected else 'raised',
                                         background='#91ccff' if selected else self.default_bg)
        elif self.send(code, self.modifiers):
            self.clear_modifiers()
