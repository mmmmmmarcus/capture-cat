# Regression checklist

Run `bash Tools/test.sh` from the checkout. The four suites cover image processing and geometry, offscreen pointer routing and focus, mixed-language OCR, and app integration.

For a manual pass on an authorized Mac, verify the following.

1. Record a different shortcut in Settings, relaunch and confirm it works. Restore ⌥Z.
2. Open a menu, summon selection and check that Escape restores the cursor without dismissing the underlying menu. Repeat on a second display and cancel with the shortcut.
3. Drag a region, click a highlighted element, then use Space to capture a window. Compare the output with the frozen desktop. Check shadows and Retina resolution.
4. Press Tab and select bilingual text. Paste into a scratch document. Right-click a known color and verify the hex value.
5. Drag a preview to pin it, capture again and edit the original pin. Verify undo, redo, copy and saving to a temporary folder.
6. Deny each permission on a test account and verify feedback, cancellation and recovery after granting it.
