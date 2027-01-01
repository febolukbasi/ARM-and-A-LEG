"""Chatterbox Turbo, several lines of one speaker at once: four times faster on a processor than line by line."""
import torch, torch.nn.functional as F
from transformers.generation.logits_process import LogitsProcessorList, RepetitionPenaltyLogitsProcessor, TemperatureLogitsWarper, TopKLogitsWarper, TopPLogitsWarper
from chatterbox.tts_turbo import punc_norm, S3GEN_SIL


@torch.inference_mode()
def tokens(act, lines, temperature=.8, longest=1000):
    t3 = act.t3
    half = next(t3.tfmr.parameters()).dtype
    rows = []
    for line in lines:
        ids = act.tokenizer(punc_norm(line), return_tensors='pt').input_ids
        start = t3.hp.start_speech_token * torch.ones_like(ids[:, :1])
        rows.append(t3.prepare_input_embeds(t3_cond=act.conds.t3, text_tokens=ids, speech_tokens=start, cfg_weight=0.0)[0][0])
    n, size = len(rows), max(len(r) for r in rows)
    x = torch.zeros(n, size, rows[0].shape[1])
    mask = torch.zeros(n, size, dtype=torch.long)
    for i, r in enumerate(rows):                                  # shorter ones are padded in front
        x[i, size - len(r):] = r
        mask[i, size - len(r):] = 1
    place = (mask.cumsum(1) - 1).clamp(min=0)
    warp = LogitsProcessorList([TemperatureLogitsWarper(temperature), TopKLogitsWarper(1000), TopPLogitsWarper(.95)])
    again = RepetitionPenaltyLogitsProcessor(1.2)
    said = torch.full((n, 1), t3.hp.start_speech_token)
    done = torch.zeros(n, dtype=torch.bool)
    past = None
    for _ in range(longest):
        out = t3.tfmr(inputs_embeds=x.to(half), attention_mask=mask, position_ids=place, past_key_values=past, use_cache=True)
        past = out.past_key_values
        logits = t3.speech_head(out[0][:, -1].float())
        nxt = torch.multinomial(F.softmax(again(said, warp(said, logits)), -1), 1)
        nxt[done] = t3.hp.stop_speech_token
        said = torch.cat([said, nxt], 1)
        done |= nxt[:, 0] == t3.hp.stop_speech_token
        if done.all():
            break
        x = t3.speech_emb(nxt)
        mask = torch.cat([mask, torch.ones(n, 1, dtype=torch.long)], 1)
        place = mask.sum(1, keepdim=True) - 1
    return [row[1:][row[1:] < 6561] for row in said]


@torch.inference_mode()
def sound(act, speech):
    speech = torch.cat([speech, torch.tensor([S3GEN_SIL] * 3)])
    wav, _ = act.s3gen.inference(speech_tokens=speech, ref_dict=act.conds.gen, n_cfm_timesteps=2)
    return act.watermarker.apply_watermark(wav.squeeze(0).numpy(), sample_rate=act.sr)
