# Qwen Draft

A local Qwen3.5 assistant for programming, browser mini-games, and widgets. The evaluation covers a basketball draft across eras, duplicate-pick debugging, and a scoreboard widget.

## Model options

The profiles target Windows computers with around 8 GB of GPU memory.

| Profile | Base model | Ollama download size | Default context |
| --- | --- | --- | --- |
| `qwen-draft:4b` | [Qwen3.5-4B Q4_K_M](https://ollama.com/library/qwen3.5:4b-q4_K_M) | About 3.3 GB | 8,192 tokens |
| `qwen-draft:9b` | [Qwen3.5-9B Q4_K_M](https://ollama.com/library/qwen3.5:9b-q4_K_M) | About 6.6 GB | 4,096 tokens |

The 4B profile leaves more GPU memory for longer prompts and other applications. Try 9B for more demanding coding tasks. Actual model placement depends on available GPU memory and context length. Run `ollama ps` after a response and check the `PROCESSOR` column.

## Run on Windows

Install and open [Ollama for Windows](https://ollama.com/download/windows). Run these commands from the project directory in PowerShell.

```powershell
.\setup.ps1
ollama run qwen-draft:4b
```

Set up the larger profile separately.

```powershell
.\setup.ps1 -Size 9b
ollama run qwen-draft:9b
```

Try this prompt after starting the chat.

> Build an original basketball draft mini-game with players from three eras. Make it work in one HTML file. Use fictional players and synthetic ratings. Use the turn order A–B–B–A–A–B, prevent repeat picks, and add a reset button.

To customize the system prompt or runtime parameters, edit the [Modelfile](Modelfile) and rerun `setup.ps1` for the profile you want to update.

## Evaluate the profiles

Both profiles receive the same [tasks](eval/prompts.json) in separate requests with a default evaluation context of 4,096 tokens. Responses, criteria, and token rates are written to the local `results/` directory.

```powershell
.\evaluate.ps1 -Model qwen-draft:4b
ollama ps
.\evaluate.ps1 -Model qwen-draft:9b
ollama ps
```

Pass `-Model qwen3.5:4b-q4_K_M` to compare with the base model. Open the generated HTML in a browser and check it against the criteria in each JSON report. A `done_reason` value of `length` means the response hit the generation limit. To evaluate with reasoning enabled and more space for the response, run `.\evaluate.ps1 -Think -Context 8192`.

## Model customization

`ollama create` applies the system prompt and runtime options to the profile. Ollama downloads the original model weights separately.

For weight fine-tuning, collect verified prompt-and-solution pairs and reserve a separate evaluation set. A QLoRA adapter for 4B is a possible next step. On an 8 GB GPU, start with a short context and small batch size, then measure peak memory use. Publish the adapter separately with a model card and a link to the base model.

The base models are licensed under Apache 2.0. [Qwen3.5-4B model card](https://huggingface.co/Qwen/Qwen3.5-4B) · [Qwen3.5-9B model card](https://huggingface.co/Qwen/Qwen3.5-9B)
