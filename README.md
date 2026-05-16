# probe-sh

A lightweight, concurrent Bash script that checks the availability of HTTP/HTTPS endpoints in parallel and reports their live status with colour-coded output.

---

## Features

- Concurrent endpoint checking with a configurable parallel job limit
- Synchronized terminal output via `flock` — no garbled or missing URLs
- Graceful `Ctrl-C` shutdown — kills all child processes and cleans up temp files
- `.conf` based configuration with support for comments and blank lines
- Possible to modify connection timeout and max transfer time per request

---

## Requirements

| Requirement | Version       | Notes                                     |
|-------------|---------------|-------------------------------------------|
| Bash        | 4.3+          | Required for `wait -n`                    |
| curl        | Any           |                                           |
| flock       | Any           | Part of `util-linux`, pre-installed on most Linux distros |
| tput        | Any           | Optional — used for colour output         |

> **macOS users:** The default Bash on macOS is 3.x. Install a newer version via Homebrew:
> ```bash
> brew install bash
> ```
> Note: `flock` is also not available by default on macOS. Install via:
> ```bash
> brew install util-linux
> ```

---

## Project Structure

```
probe-sh/
├── probe.sh              # Main script
├── endpoints.conf.sample # Sample configuration file for reference
├── README.md
└── LICENSE


```

---

## Installation

```bash
git clone https://github.com/TheShantanu-1212/probe-sh.git
cd probe-sh
cp endpoints.conf.sample endpoints.conf
chmod +x probe.sh
```

---

## Usage

**1. Add your endpoints to `endpoints.conf`, one per line**

Blank lines and lines starting with `#` are ignored.

**2. Run the script:**

```bash
./probe.sh
```

---

## Sample Output

![probe-sh sample output](assets/sample_output.png)


---

## Configuration

### `endpoints.conf`

One endpoint per line. Lines starting with `#` and blank lines are ignored:

```
# This is a comment
https://api.example.com

https://www.example.com
```

### Script Variables

These variables at the top of `probe.sh` can be adjusted:

| Variable            | Default         | Description                                    |
|---------------------|-----------------|------------------------------------------------|
| `FILE`              | `endpoints.conf`| Path to the endpoints configuration file       |
| `MAX_JOBS`          | `20`            | Max number of parallel checks at once          |
| `CONNECTION_TIMEOUT` | `3s`            | Max time to establish a TCP connection         |
| `MAX_TIMEOUT`        | `7s`            | Max total time per request including transfer  |

---

## Interrupt Handling

Pressing `Ctrl-C` at any time will:

1. Trigger the `cleanup()` handler via `SIGINT`
2. Terminate all tracked background subshells
3. Send `SIGTERM` to the entire process group
4. Delete the temporary lockfile
5. Print a confirmation message and exit with code `130`

`SIGTERM` (sent by `kill`, systemd, Docker, etc.) is also handled identically.

---

## How It Works

- Each endpoint is checked in a background subshell (`&`) running `curl`
- A counting semaphore using `wait -n` keeps concurrent jobs at or below `MAX_JOBS`
- A `flock` lockfile serializes terminal writes across all subshells, preventing interleaved output
- `curl` follows redirects (`-L`) and reports the final HTTP status code
- Any status code in the `2xx`–`3xx` range is considered `[UP]`; anything else is `[DOWN]`

---

## License

MIT License — feel free to use, modify, and distribute.
