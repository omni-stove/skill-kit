# write

```mermaid
flowchart TD
  input{input file?}
  input -- "plot" --> exists{story file exists?}
  exists -- "yes" --> ask[/asks: overwrite it?/]
  ask -- "no" --> stop[ends]
  ask -- "yes" --> key
  exists -- "no" --> key{GEMINI_API_KEY<br/>is set?}
  key -- "yes" --> gemini[WRITE_GEMINI_MODEL writes it<br/>from the plot alone<br/>default gemini-4-neon]
  key -- "no" --> write[every Scene is written<br/>from the plot alone, without the guards]
  gemini -- "fails" --> without[/"told why; asks: write it<br/>without Gemini?"/]
  without -- "no" --> stop
  without -- "yes" --> write
  gemini --> check
  write --> check[the file is checked and fixed<br/>by the guards, overridden by<br/>author-rules.md at the repo root,<br/>and formatted by author-format.sh<br/>there too when it exists]
  input -- "story:<br/>revise as the user says" --> check
  check --> reply[/"complete + findings left<br/>for the user to decide.<br/>y: finish<br/>or say what to revise"/]
  reply -- "revise" --> check
```
