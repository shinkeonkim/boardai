# Splendor Card Vision Spike - REPORT

```yaml
status: not_started
gate: pending
last_updated: 2026-07-20
```

이 문서는 [M0.5 게이트](../../docs/11-roadmap.md#m05--splendor-card-vision-spike) 판정에 사용됩니다.
스파이크 진행 중 실시간으로 갱신하며, 종료 시 최종 판정을 남깁니다.

## 성공 기준 대비 진행 상황

| 지표 | 목표 | 현재 | 상태 |
|---|---|---|---|
| 단일 카드 필드별 정확도 (S1) | ≥ 97% | - | not started |
| 회전 각도별 정확도 격차 (S2) | < 1%p | - | not started |
| 다중 카드 정확도 차이 (S4 vs S1) | < 2%p | - | not started |
| 부분 노출 레벨 판별 (S5) | ≥ 95% | - | not started |
| 온-디바이스 Detect+Recognize 지연 | ≤ 250 ms | - | not started |

## 접근 비교

| 항목 | 접근 A (ID 매칭) | 접근 B (필드 인식) |
|---|---|---|
| 구현 상태 | not started | not started |
| 단일 카드 정확도 | - | - |
| 회전 격차 | - | - |
| 리소스 사용 | - | - |

## 마일스톤

- [ ] 데이터셋 수집 (S1~S6)
- [ ] 라벨링 파이프라인
- [ ] 접근 A 프로토타입
- [ ] 접근 B 프로토타입
- [ ] 지연/리소스 벤치
- [ ] 최종 리포트 작성
- [ ] 채택된 접근을 게임 서브프로젝트로 이관

## 참고

- 초기 참고 이미지: `private-assets/`
- 카드/토큰/귀족 시각 특징: [docs/12-splendor-card-vision-spike.md §3.0](../../docs/12-splendor-card-vision-spike.md#30-실물-컴포넌트-시각-특징-사전-관측)
