# KAHANIQ Database ERD

```mermaid
erDiagram
    User ||--|| Profile : has
    User ||--o| Creator : becomes
    User ||--|| Wallet : owns
    User ||--o{ Conversation : participates
    User ||--o{ MemoryFact : isolates
    User ||--o{ MemorySummary : isolates
    User ||--o{ RelationshipState : tracks

    Creator ||--o{ Story : authors
    Creator ||--o{ Character : designs

    Story ||--o{ StoryVersion : versions
    Story ||--o{ Character : features
    Story ||--o{ Media : contains
    Story ||--o{ Comment : receives
    Story ||--o{ Like : receives
    Story ||--o{ Rating : receives
    Story ||--o{ Conversation : hosts

    Conversation ||--o{ Message : stores
    Conversation ||--o{ MemoryFact : extracts
    Conversation ||--o{ MemorySummary : summarizes

    Wallet ||--o{ Transaction : records
```
