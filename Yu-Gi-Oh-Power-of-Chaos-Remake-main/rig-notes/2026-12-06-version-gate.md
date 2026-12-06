# Rig notes - 2026-12-06 - version gate / cross-version online

## The message and the line behind it
"Versions are incompatible, please update to the latest version" is Online.version_mismatch_text
(autoload/online_service.gd:1240-1241), shown when Lan.status_error == "version_mismatch"
(scenes/lan/lan_connect.gd:479-480; online_hub.gd:3505 err_version).

It is set by Lan._reject_version (autoload/lan.gd:1014-1017), called from _on_hello:
- line 997: `if parts.size() >= 4 and parts[0] == HELLO_MAGIC and parts[1] == game and parts[3] != str(PROTOCOL_VERSION)`
- line 996: the same refusal for a hello that carries no number at all (old magic).

What it compares: a protocol NUMBER, the fourth field of the HELLO text line
("POCLAN3\ngame\nname\nN", send side line 469). Not the app version string, not a pack hash, not an
engine build id.

## No regression in .93-.95
PROTOCOL_VERSION := 6 in b92 (338bd20), b94 (cd7065b) and .95 (e393845). The hello send and the whole
parse are byte-identical. `git diff 338bd20..e393845 -- game/autoload/lan.gd` is two added lines, both
the account_banned status detail. The gate arrived with fefcb340 ("Compuerta de version + rotulo Abdo"),
where the number went to 6; lan.gd:36 records it as a user decision at .80.

## Measured: .92 against .95, clean
b92 host + .95 guest, two processes, two engines, relay on 127.0.0.1:8099, yugi, scenario none, 800
frames, surrender at 400.
- both connected: lan state=4 players=2
- host: "Duel ended: you won winner=1" f=564; guest: "Duel ended: CPU won winner=2" f=559
- both rc=0 with trailer, no version line in either log.
So .92-versus-.95 cannot be what produced the message.

## Measured: .73 against .95, with the gate relaxed on both sides
.73 (PROTOCOL_VERSION 4) host + .95 guest: connected, duel finished, host won f=555, guest CPU won f=559.
Then .73 sending an old-style version-less POCLAN2 hello: the patched .95 accepted it, duel finished the
same way (host won f=563). No mismatch, no desync, complementary results.
Caveat: on both of those runs the .95 guest threw a teardown error after the result and did not print
done-scene or CLIENT_EXIT. See below.

## PRE-EXISTING: the .95 harness teardown error, not from the patch
"Cannot call method 'get' on a previously freed instance" at net_client.gd:1405, then the guest hangs to
rc=124 with no done-scene. CONTROL: .95 host against .95 guest, same flags, both sides on the patched
tree - the guest shows the same error and the same hang. So it appears with no version difference at all:
a harness teardown read of scene/duel state after the scene has been freed, hit by whichever side the
other closes first. Not caused by the gate patch and not caused by playing an old build. Owed: guard that
read with is_instance_valid.

## The patch
commit 40212729fbee6d8db30d4d4ad14ec0d0075cf233 on reference, on top of e80e90cd.
game/autoload/lan.gd, one file, +9/-6. Both reject branches become a VERSION-WARN log line and continue;
the old-magic hello completes the handshake instead of closing the session. That is the change that makes
"a new build can play an old one" true, because an old build has no gate to relax - only the new side can
be made to accept.
