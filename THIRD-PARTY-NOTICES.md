# Third-party notices

`@kama/imagediff` is licensed MIT OR Apache-2.0 (`LICENSE-MIT`, `LICENSE-APACHE`). This file holds the notices of other
people's work that the package carries, which travel with every copy of a program built on it.

## NVIDIA's FLIP

`src/flip.kama` ports FLIP, standard (LDR), from `src/cpp/FLIP.h` of NVIDIA's FLIP at
[`NVlabs/flip` `d3ab02a4`](https://github.com/NVlabs/flip/tree/d3ab02a4425eb167d8a4021b382a2bafc6e6c838) (v1.7's C++,
with PR #45's mean summed in a double), and carries the same notice in its header, as clause 1 asks. A program that
calls `compareFlip` contains that port, so its documentation carries the notice below, as clause 2 asks. The text is
FLIP's `LICENSE` at that commit, verbatim.

```
BSD 3-Clause License

Copyright (c) 2020-2025, NVIDIA CORPORATION & AFFILIATES. All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this
list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice,
this list of conditions and the following disclaimer in the documentation
and/or other materials provided with the distribution.

3. Neither the name of the copyright holder nor the names of its
contributors may be used to endorse or promote products derived from
this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

SPDX-FileCopyrightText: Copyright (c) 2020-2025 NVIDIA CORPORATION & AFFILIATES
SPDX-License-Identifier: BSD-3-Clause
```

**Not carried:** `tools/fetch-flip.sh` fetches FLIP's `FLIP.h` for the reference program (`tools/reference/`, run by
hand) and NVIDIA's own test images for the tests, into git-ignored folders, once per machine. None of it is in this
repository or in any program built on the package.
