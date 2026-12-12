import unittest
import sys

from virtual_keyboard import keyboard_layout


class KeyboardTests(unittest.TestCase):
    def test_ansi_104(self):
        keys = list(keyboard_layout())
        self.assertEqual(len(keys), 104)
        codes = set(range(4, 0x64)) - {0x32} | {0x65} | set(range(0xe0, 0xe8))
        self.assertEqual({key[1] for key in keys}, codes)
        for i, (label, _, x, y, w, h) in enumerate(keys):
            for other, _, a, b, c, d in keys[:i]:
                self.assertFalse(min(x+w, a+c) - max(x, a) > 0.001 and
                                 min(y+h, b+d) - max(y, b) > 0.001, (label, other))

    @unittest.skipUnless(sys.platform == 'win32', 'Windows GUI check')
    def test_popup(self):
        import tkinter as tk
        from virtual_keyboard import VirtualKeyboard
        root = tk.Tk()
        root.withdraw()
        self.addCleanup(root.destroy)
        sent = []

        def send(code, mod):
            sent.append((code, mod))
            return True

        popup = VirtualKeyboard(root, send, lambda: None, tk.StringVar())
        popup.set_available(False)
        popup.buttons[4].invoke()
        self.assertFalse(sent)
        popup.set_available(True)
        for key in (0xe0, 0xe5, 0xe2, 0xe2, 0x16, 0x58, 0x29):
            popup.buttons[key].invoke()
        self.assertEqual(sent, [(0x16, 33), (0x58, 0), (0x29, 0)])
        popup.buttons[0xe1].invoke()
        popup.set_available(False)
        self.assertEqual(popup.modifiers, 0)
