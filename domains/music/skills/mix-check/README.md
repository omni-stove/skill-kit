# mix-check

```mermaid
flowchart TD
  input[/"the mix, plus any reference tracks<br/>and the kick and bass stems"/] --> measure[the mix is measured]
  measure --> ref{reference given?}
  ref -- "yes" --> report[/"what is off in each check<br/>against the references,<br/>and what to change"/]
  ref -- "no" --> noref[/"what is off in each check,<br/>and a request for a reference<br/>to compare the band balance with"/]
```
