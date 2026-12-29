"""Speaks sentences with Pocket TTS. Started by bymyheart with Pocket TTS's own Python.

Reads one JSON order on standard input and prints "made <path>" after every file.
Loading the model takes longer than a sentence, so one run loads it once.
"""

import json
import os
import subprocess
import sys

# The model leaves up to a second of silence around a clip. Same trim as q-hablo-audio.
TRIM = (
    "silenceremove=start_periods=1:start_threshold=-40dB:start_silence=0.02,areverse,"
    "silenceremove=start_periods=1:start_threshold=-40dB:start_silence=0.08,areverse"
)

# Shorter than this is no word; the trim took a quiet one for silence.
SHORTEST_SECONDS = 0.12


def ffmpeg(rate, samples, *output):
    command = ["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(rate), "-ac", "1", "-i", "-", *output]
    return subprocess.run(command, input=samples, stdout=subprocess.PIPE, check=True).stdout


def trimmed(rate, samples):
    kept = ffmpeg(rate, samples, "-af", TRIM, "-f", "s16le", "-")
    return kept if len(kept) >= SHORTEST_SECONDS * rate * 2 else samples


def main():
    from pocket_tts import TTSModel

    order = json.load(sys.stdin)
    model = TTSModel.load_model(language=order["model"])
    voice = model.get_state_for_audio_prompt(order["voice"])

    for job in order["jobs"]:
        audio = model.generate_audio(voice, job["text"]).flatten().clamp(-1, 1)
        samples = trimmed(model.sample_rate, (audio * 32767).short().cpu().numpy().tobytes())
        os.makedirs(os.path.dirname(job["path"]), exist_ok=True)
        # Written beside it first: a half-finished file must never look finished.
        draft = f"{job['path']}.{os.getpid()}.part"
        try:
            ffmpeg(model.sample_rate, samples, "-c:a", "libopus", "-b:a", "64k", "-f", "ogg", draft)
            os.replace(draft, job["path"])
        finally:
            if os.path.exists(draft):
                os.remove(draft)
        print("made " + job["path"], flush=True)


if __name__ == "__main__":
    main()
