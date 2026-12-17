class_name ThirdPartyNotices
extends RefCounted
## The third-party notices travel inside the package as text, not as a file the export has
## to carry: the public-repo policy allows only scripts and scenes under game/, and a build
## that reaches out to a repository for its own licences breaks with no connection.
## tools/tests/test_public_policy.py keeps this file inside what a build may contain.

const TEXT := """# Third-party notices

## Audio conversion

The Windows converter uses SoundFile 0.13.1 (BSD-3-Clause), CFFI (MIT) and
libsndfile 1.2.2 (LGPL-2.1-or-later), including Vorbis/OGG codec components.
These notices are shown in this dialog, together with the matching
libsndfile 1.2.2 source archive and the Xiph codec copyright notices.

Sources: https://github.com/bastibe/python-soundfile/tree/0.13.1,
https://github.com/libsndfile/libsndfile/tree/1.2.2,
https://github.com/xiph/vorbis/tree/v1.3.7,
https://github.com/xiph/ogg/tree/v1.3.5.

## Android tools downloaded by the launcher

The optional APK builder prepares tools in `PoC Data/android/tools/`, separate
from game resources. Downloads are from the official upstream releases and
verified against pinned SHA-256 hashes. Tool archives are removed after extraction;
their bundled notices and license files remain with the installed tools.

- Godot 4.7.2 and matching export templates: MIT and upstream third-party notices.
  https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable
- Eclipse Temurin OpenJDK 21: GPLv2 with Classpath Exception and bundled notices.
  https://adoptium.net/about/ and https://openjdk.org/legal/gplv2+ce.html
- Google Android SDK Build Tools 35.0.1 and Platform Tools 37.0.1: Android SDK
  license and included notices. The launcher links the terms and requires acceptance
  before initial setup: https://developer.android.com/studio/terms

No developer signing key is distributed. A persistent debug key is generated
locally in `PoC Data/android/signing/` for the user's own builds.

## Feather icons

The SVG icons embedded in game/scenes/launcher/launcher_controls.gd are based on
Feather (volume-2, volume-x, settings, x, check).
Upstream: https://github.com/feathericons/feather
License source: https://github.com/feathericons/feather/blob/main/LICENSE

The following license applies only to those icons, not to the rest of this project.

The MIT License (MIT)

Copyright (c) 2013-2023 Cole Bemis

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

## Droid Sans Fallback (the Japanese fallback face and the subset this project derives from it)

`game/assets/fonts/DroidSansFallback-ja-subset.ttf` is a DERIVED WORK: a subset of Droid Sans
Fallback, cut to the Japanese codepoints this project's own strings use. The full face it is cut
from, `DroidSansFallbackFull.ttf`, is NOT distributed in this build - it stays on the build machine
and is passed to the generator - but both the full face and this subset are covered by the notice
below, because a derived file with no notice is the same gap one step downstream.

Droid Sans Fallback is published by the Android Open Source Project:
  https://android.googlesource.com/platform/frameworks/base/+/master/data/fonts/
The subset is regenerated with `python3 tools/subset_ja_font.py --source <full DroidSansFallbackFull.ttf>`;
the selection rule lives in that script's header.

Copyright (C) 2006, 2007, 2008, 2009, 2010 Google Inc. Droid is a trademark of Google Inc.
Licensed under the Apache License, Version 2.0. The complete licence text follows, as Apache 2.0
section 4(a) requires it to travel with the work.


                                 Apache License
                           Version 2.0, January 2004
                        http://www.apache.org/licenses/

   TERMS AND CONDITIONS FOR USE, REPRODUCTION, AND DISTRIBUTION

   1. Definitions.

      "License" shall mean the terms and conditions for use, reproduction,
      and distribution as defined by Sections 1 through 9 of this document.

      "Licensor" shall mean the copyright owner or entity authorized by
      the copyright owner that is granting the License.

      "Legal Entity" shall mean the union of the acting entity and all
      other entities that control, are controlled by, or are under common
      control with that entity. For the purposes of this definition,
      "control" means (i) the power, direct or indirect, to cause the
      direction or management of such entity, whether by contract or
      otherwise, or (ii) ownership of fifty percent (50%) or more of the
      outstanding shares, or (iii) beneficial ownership of such entity.

      "You" (or "Your") shall mean an individual or Legal Entity
      exercising permissions granted by this License.

      "Source" form shall mean the preferred form for making modifications,
      including but not limited to software source code, documentation
      source, and configuration files.

      "Object" form shall mean any form resulting from mechanical
      transformation or translation of a Source form, including but
      not limited to compiled object code, generated documentation,
      and conversions to other media types.

      "Work" shall mean the work of authorship, whether in Source or
      Object form, made available under the License, as indicated by a
      copyright notice that is included in or attached to the work
      (an example is provided in the Appendix below).

      "Derivative Works" shall mean any work, whether in Source or Object
      form, that is based on (or derived from) the Work and for which the
      editorial revisions, annotations, elaborations, or other modifications
      represent, as a whole, an original work of authorship. For the purposes
      of this License, Derivative Works shall not include works that remain
      separable from, or merely link (or bind by name) to the interfaces of,
      the Work and Derivative Works thereof.

      "Contribution" shall mean any work of authorship, including
      the original version of the Work and any modifications or additions
      to that Work or Derivative Works thereof, that is intentionally
      submitted to Licensor for inclusion in the Work by the copyright owner
      or by an individual or Legal Entity authorized to submit on behalf of
      the copyright owner. For the purposes of this definition, "submitted"
      means any form of electronic, verbal, or written communication sent
      to the Licensor or its representatives, including but not limited to
      communication on electronic mailing lists, source code control systems,
      and issue tracking systems that are managed by, or on behalf of, the
      Licensor for the purpose of discussing and improving the Work, but
      excluding communication that is conspicuously marked or otherwise
      designated in writing by the copyright owner as "Not a Contribution."

      "Contributor" shall mean Licensor and any individual or Legal Entity
      on behalf of whom a Contribution has been received by Licensor and
      subsequently incorporated within the Work.

   2. Grant of Copyright License. Subject to the terms and conditions of
      this License, each Contributor hereby grants to You a perpetual,
      worldwide, non-exclusive, no-charge, royalty-free, irrevocable
      copyright license to reproduce, prepare Derivative Works of,
      publicly display, publicly perform, sublicense, and distribute the
      Work and such Derivative Works in Source or Object form.

   3. Grant of Patent License. Subject to the terms and conditions of
      this License, each Contributor hereby grants to You a perpetual,
      worldwide, non-exclusive, no-charge, royalty-free, irrevocable
      (except as stated in this section) patent license to make, have made,
      use, offer to sell, sell, import, and otherwise transfer the Work,
      where such license applies only to those patent claims licensable
      by such Contributor that are necessarily infringed by their
      Contribution(s) alone or by combination of their Contribution(s)
      with the Work to which such Contribution(s) was submitted. If You
      institute patent litigation against any entity (including a
      cross-claim or counterclaim in a lawsuit) alleging that the Work
      or a Contribution incorporated within the Work constitutes direct
      or contributory patent infringement, then any patent licenses
      granted to You under this License for that Work shall terminate
      as of the date such litigation is filed.

   4. Redistribution. You may reproduce and distribute copies of the
      Work or Derivative Works thereof in any medium, with or without
      modifications, and in Source or Object form, provided that You
      meet the following conditions:

      (a) You must give any other recipients of the Work or
          Derivative Works a copy of this License; and

      (b) You must cause any modified files to carry prominent notices
          stating that You changed the files; and

      (c) You must retain, in the Source form of any Derivative Works
          that You distribute, all copyright, patent, trademark, and
          attribution notices from the Source form of the Work,
          excluding those notices that do not pertain to any part of
          the Derivative Works; and

      (d) If the Work includes a "NOTICE" text file as part of its
          distribution, then any Derivative Works that You distribute must
          include a readable copy of the attribution notices contained
          within such NOTICE file, excluding those notices that do not
          pertain to any part of the Derivative Works, in at least one
          of the following places: within a NOTICE text file distributed
          as part of the Derivative Works; within the Source form or
          documentation, if provided along with the Derivative Works; or,
          within a display generated by the Derivative Works, if and
          wherever such third-party notices normally appear. The contents
          of the NOTICE file are for informational purposes only and
          do not modify the License. You may add Your own attribution
          notices within Derivative Works that You distribute, alongside
          or as an addendum to the NOTICE text from the Work, provided
          that such additional attribution notices cannot be construed
          as modifying the License.

      You may add Your own copyright statement to Your modifications and
      may provide additional or different license terms and conditions
      for use, reproduction, or distribution of Your modifications, or
      for any such Derivative Works as a whole, provided Your use,
      reproduction, and distribution of the Work otherwise complies with
      the conditions stated in this License.

   5. Submission of Contributions. Unless You explicitly state otherwise,
      any Contribution intentionally submitted for inclusion in the Work
      by You to the Licensor shall be under the terms and conditions of
      this License, without any additional terms or conditions.
      Notwithstanding the above, nothing herein shall supersede or modify
      the terms of any separate license agreement you may have executed
      with Licensor regarding such Contributions.

   6. Trademarks. This License does not grant permission to use the trade
      names, trademarks, service marks, or product names of the Licensor,
      except as required for reasonable and customary use in describing the
      origin of the Work and reproducing the content of the NOTICE file.

   7. Disclaimer of Warranty. Unless required by applicable law or
      agreed to in writing, Licensor provides the Work (and each
      Contributor provides its Contributions) on an "AS IS" BASIS,
      WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or
      implied, including, without limitation, any warranties or conditions
      of TITLE, NON-INFRINGEMENT, MERCHANTABILITY, or FITNESS FOR A
      PARTICULAR PURPOSE. You are solely responsible for determining the
      appropriateness of using or redistributing the Work and assume any
      risks associated with Your exercise of permissions under this License.

   8. Limitation of Liability. In no event and under no legal theory,
      whether in tort (including negligence), contract, or otherwise,
      unless required by applicable law (such as deliberate and grossly
      negligent acts) or agreed to in writing, shall any Contributor be
      liable to You for damages, including any direct, indirect, special,
      incidental, or consequential damages of any character arising as a
      result of this License or out of the use or inability to use the
      Work (including but not limited to damages for loss of goodwill,
      work stoppage, computer failure or malfunction, or any and all
      other commercial damages or losses), even if such Contributor
      has been advised of the possibility of such damages.

   9. Accepting Warranty or Additional Liability. While redistributing
      the Work or Derivative Works thereof, You may choose to offer,
      and charge a fee for, acceptance of support, warranty, indemnity,
      or other liability obligations and/or rights consistent with this
      License. However, in accepting such obligations, You may act only
      on Your own behalf and on Your sole responsibility, not on behalf
      of any other Contributor, and only if You agree to indemnify,
      defend, and hold each Contributor harmless for any liability
      incurred by, or claims asserted against, such Contributor by reason
      of your accepting any such warranty or additional liability.

   END OF TERMS AND CONDITIONS

   APPENDIX: How to apply the Apache License to your work.

      To apply the Apache License to your work, attach the following
      boilerplate notice, with the fields enclosed by brackets "[]"
      replaced with your own identifying information. (Don't include
      the brackets!)  The text should be enclosed in the appropriate
      comment syntax for the file format. We also recommend that a
      file or class name and description of purpose be included on the
      same "printed page" as the copyright notice for easier
      identification within third-party archives.

   Copyright [yyyy] [name of copyright owner]

   Licensed under the Apache License, Version 2.0 (the "License");
   you may not use this file except in compliance with the License.
   You may obtain a copy of the License at

       http://www.apache.org/licenses/LICENSE-2.0

   Unless required by applicable law or agreed to in writing, software
   distributed under the License is distributed on an "AS IS" BASIS,
   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
   See the License for the specific language governing permissions and
   limitations under the License.

## Field background photos (Wikimedia Commons photos, darkened and fitted into the Joey board)

- 2846 Necrovalley: https://commons.wikimedia.org/wiki/File:Thebes,_Luxor,_Egypt,_Valley_of_the_Kings_from_above.jpg | CC BY 4.0 | Vyacheslav Argenberg
- 2576 Fallen Paradise: https://commons.wikimedia.org/wiki/File:Sky_Forest_Clouds.jpg | CC0 | unknown author
- 2577 Fallen Paradise of the Sacred Beasts: https://commons.wikimedia.org/wiki/File:Sunset_sky_water.jpg | CC0 | unknown author
- 2645 Skyscraper: https://commons.wikimedia.org/wiki/File:Dubai_skyscrapers_at_night_2011.jpg | CC0 | Michaelbibin from Pixabay
- 2646 Skyscraper 2 - Hero City: https://commons.wikimedia.org/wiki/File:Skyscrapers_and_traffic_in_city_(Unsplash).jpg | CC0 | Alexander Pidgeon is400o
- 2680 Wedju Temple: https://commons.wikimedia.org/wiki/File:Temple_of_Edfu,_Columns,_Egypt.jpg | CC BY 4.0 | Vyacheslav Argenberg
- 2697 A Legendary Ocean: https://commons.wikimedia.org/wiki/File:Great_Barrier_Reef_011_(5441015088).jpg | CC BY 2.0 | Steve Evans from Citizen o
- 2760 Array of Revealing Light: https://commons.wikimedia.org/wiki/File:Light_rays_through_storm_clouds_(M%C3%A1laga,_Mar_2026).jpg | CC BY 4.0 | Alan Grant
- 3078 Pandemonium: https://commons.wikimedia.org/wiki/File:Lightning_in_Christmas_Valley_(48056367752).jpg | Public domain | BLM Oregon & Washington
- 2619 Mound of the Bound Creator: https://commons.wikimedia.org/wiki/File:Mysterious_ancient_mound,_Nangarhar_-g.jpg | CC BY 2.0 | Todd Huffman from Phoenix,
"""
