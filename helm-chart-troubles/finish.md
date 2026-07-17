# Done

Three faults, three fixes, one healthy release — and all of it survives the next `helm upgrade`.

**Debrief questions:**

- Why is fixing via values better than `kubectl edit` here?
- How would you have caught the bad image tag *before* deploying?
- The chart is unpinned. What could go wrong in six months?
