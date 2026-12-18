# Experimental file-logger I/O observer

`GODOT_NG_TRACE_LOG_IO=1` enables separate CPU wall timers around `RotatedFileLogger::logv`'s `FileAccess::store_string` and `flush`. Default off. `GODOT_NG_TRACE_LOG_IO_MIN_USEC` defaults to100000; zero emits every measured write for small diagnostic fixtures.

Slow records use raw C stderr to bypass the measured logger. Fields: OS monotonic start/end ticks, store/flush microseconds, formatted byte count before ANSI removal, Godot thread ID/main-thread flag and the logger path. No message content is copied into these records. Godot thread IDs are not OS TIDs. Formatting/regex work, log rotation/open/backup operations and other file I/O are outside the timers. This changes neither ordinary log payloads nor the file-writing strategy.

Linux final build42.94s exits0, SHA256 bd7c06593fc8611c281e7217e4424230854450be90ef3357a01b699c564e1c30. Three fresh headless modes verify identical1510-byte actual file payloads, UTF-8/ANSI/large formatting buffers/stderr, diagnostics0/7/0, filtering and nonrecursive output. Explicit path routing uses `--log-file <path>`; `--log-file=<path>` did not route in the tested engine.

A394-focused-frame normal live game run, all three uniform caches and existing async shader cache enabled, exits0 with four day/night/blue-light segments. No >=100ms logger event observed; max frame153.068ms. Earlier multi-second waits did not reproduce, so their cause is not established by this acquisition. No unchanged retry or asynchronous logger rewrite is justified. This is diagnostic evidence, not a portable FPS improvement or native Windows validation.

Game evidence: `docs/test-reviews/log-file-io-20261215/` in the current Harbortown worktree contains the isolated patch/source, exact build identities, raw probes/actual file logs, live markers/host samples/images and auditors. Installed pinned editor/templates and all defaults remain unchanged; no upstream PR or publication.
