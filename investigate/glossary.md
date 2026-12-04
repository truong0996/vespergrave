# Glossary — EN (in-game) ↔ VN ↔ code id

> Tên riêng in-game dùng **tiếng Anh**; bản VN dùng cho string table `vi` và để giải nghĩa. `code id` dùng trong code, data, save, string key. Thêm thuật ngữ mới vào bảng phù hợp.

## Hệ thống cốt lõi
| English (in-game) | Tiếng Việt | code id | Giải thích |
|---|---|---|---|
| Wax | Sáp | `wax`, `wax_max` | Máu |
| Wax Shard | Mảnh Sáp | `wax_shard` | 4 mảnh = +1 Wax tối đa |
| Flame | Lửa | `flame`, `flame_cap` | Tài nguyên: phép, tầm nhìn (D-096: không còn hồi máu) |
| Soul | Linh Hồn | `soul`, `soul_max` | Ô năng lượng hồi máu: đầy → giữ S → +3 Wax (D-096) |
| Wick Thread | Sợi Bấc | `wick_thread` | 3 sợi = +33 Flame dự trữ |
| Remelt | Nung Lại | `remelt` | Hành động hồi máu (giữ S, cần Soul đầy) |
| Obol | Đồng Obol | `obol` | Tiền tệ |
| Guttered Remnant | Vũng Sáp Tàn | `guttered_remnant` | Để lại khi chết, chứa Obol |
| Votive Altar | Bàn Nến | `votive_altar` | Checkpoint/save |
| Sconce | Đèn Tường | `sconce` | Nguồn sáng cố định trong phòng tối |
| Funeral Barge | Thuyền Tang | `funeral_barge` | Fast travel |
| Coffin Lift | Thang Quan Tài | `coffin_lift` | Bệ quan tài đi lên/xuống trong trục dọc (`coffin_lift:<tiles>`) |
| Sigil | Ấn Khắc | `sigil` | Hệ charm |
| Inch | Tấc | `inches` | Dung lượng Sigil (chiều dài thân nến) |
| Beeswax Ring | Vòng Sáp Ong | `beeswax_ring` | +1 Inch |
| the Pricket | Gai Chân Nến | `pricket`, `pricket_level` | Vũ khí chính |
| Bell Bronze | Đồng Chuông | `bell_bronze` | Nguyên liệu nâng cấp Pricket |
| Dawn Bell / Bell Shard | Chuông Bình Minh / Mảnh Chuông | `bell_shard_1..4` | Vật phẩm cốt truyện |
| Warden | Người Giữ | — | 4 boss giữ Mảnh Chuông |
| Vigil Memory | Ký Ức Canh Thức | `vigil_memory_1..7` | Collectible lore, điều kiện ending C |
| the Vigil | Lễ Canh Thức | — | Tín ngưỡng hư cấu của thành phố |
| the Gloam | Sương U | `gloam` | Nỗi đau không được buông bỏ → nguồn quái |
| Gloam Veil | Màn Sương U | `gloam_veil` | Chặn đường, đốt bằng Ignite |
| Hatch | Cửa Sập | `hatch` | Cửa ngang trên cửa U/D, mở bằng cần gạt từ một phía (shortcut 1 chiều) |
| Iron Ring / Chandelier | Vòng Sắt / Đèn Chùm | `grapple_point` | Điểm móc Censer Chain |
| Safe point | — | `safe_point` | Điểm hồi về khi dính hazard |
| Perfect Parry | Đỡ Hoàn Hảo | `parry_perfect` | Chém trúng đòn `parryable` trong 6 f đầu |
| Clash | Va Kiếm | `parry_clash` | Chém trúng đòn `parryable` ngoài cửa sổ: không mất máu, không thưởng |
| Bell Gate | Cổng Chuông | `bell_gate` | Cổng bật/tắt bằng Bell Resonance |
| Vesper 32 | — | `vesper32` | Master palette 32 màu (11 §4) |
| `.pxt` | — | — | Sprite dạng lưới ký tự theo palette (12 §3) |

## Ability & phép
| English | Tiếng Việt | code id |
|---|---|---|
| Flicker | Chớp Lửa | `dash` |
| Smoke Flicker | Chớp Khói | `dash_phase` |
| Ignite | Bùng Cháy | `ignite` |
| Hot Wax | Sáp Nóng | `wall_cling` |
| Ash Wings | Cánh Tro | `double_jump`, `glide` |
| Glass Lantern | Lồng Kính | `swim` |
| Censer Chain | Xích Lư Hương | `grapple` |
| Comet | Sao Chổi | `super_dash` |
| Bell Resonance | Cộng Hưởng Chuông | `bell_resonance` |
| Ember Shot / Pyre Shot | Đốm Lửa / Hỏa Đàn | `spell_shot` (lv1/lv2) |
| Molten Drop / Molten Crash | Giọt Sáp Rơi / Sáp Vỡ | `spell_drop` (lv1/lv2) |
| Bell Toll / Great Toll | Hồi Chuông / Đại Chuông | `spell_toll` (lv1/lv2) |

## Vùng
| ID | English | Tiếng Việt |
|---|---|---|
| r0 | Lychgate / Vesper Steps | Cổng Nghĩa Trang / Bậc Hoàng Hôn |
| r1 | Weeping Necropolis | Nghĩa Địa Khóc |
| r2 | Ossuary Deep | Hầm Hài Cốt |
| r3 | The Chandlery | Xưởng Nến |
| r4 | Drowned Cathedral | Thánh Đường Ngập |
| r5 | The Belfry | Tháp Chuông |
| r6 | Mausoleum of Kings | Lăng Vương Giả |
| r7 | Vigil Spire | Tháp Canh Thức |
| r8 | Sunken Archive | Thư Viện Chìm |
| r9 | Undercroft Canals | Kênh Hầm |
| r10 | Ashen Orangery | Vườn Kính Tro |

## Nhân vật / boss
| English | Tiếng Việt | code id |
|---|---|---|
| Taper | Taper (cây nến mảnh) | `player` |
| The Sexton | Người Giữ Nhà Nguyện | `npc_sexton` |
| The Charcoal Scribe | Thầy Vẽ Than | `npc_scribe` |
| Grout (gargoyle) | Grout | `npc_grout` |
| The Foundry Smith | Thợ Đúc | `npc_smith` |
| The Engraver | Thợ Khắc | `npc_engraver` |
| The Archchandler / the Synod | Tổng Thợ Nến / Hội Đồng Thợ Nến | — |
| The Snuffer | Kẻ Dập Lửa | `boss_snuffer_1..3` |
| Lychgate Sentinel | Lính Canh Cổng | `boss_lychgate_sentinel` |
| The Gravewarden | Kẻ Giữ Mộ | `boss_gravewarden` |
| Ossuary Hound | Chó Săn Hầm Mộ | `boss_ossuary_hound` |
| The Wax Matron | Mẹ Sáp | `boss_wax_matron` |
| The Hollow Choir | Ca Đoàn Rỗng | `boss_hollow_choir` |
| The Bellwright | Thợ Chuông | `boss_bellwright` |
| Effigy King | Vua Tượng Sáp | `boss_effigy_king` |
| The Grieving Synod | Hội Đồng Than Khóc | `boss_grieving_synod` |
| The Unmourned | Kẻ Không Được Tiễn | `boss_unmourned` |
| The Archivist | Kẻ Lưu Trữ | `boss_archivist` |
| Lock Keeper | Người Giữ Cống | `boss_lock_keeper` |
| The Gardener | Người Làm Vườn | `boss_gardener` |

## Quái vertical slice
| English | Tiếng Việt | code id |
|---|---|---|
| Gutterling | Nến Rỉ | `gutterling` |
| Gloam Crow | Quạ U | `gloam_crow` |
| Reliquary Pilgrim | Kẻ Hành Hương | `pilgrim` |
| Weeping Statue | Tượng Khóc | `weeping_statue` |
| Coffin Crawler | Quan Tài Bò | `coffin_crawler` |
| Censer Bearer | Kẻ Cầm Lư | `censer_bearer` |
| Gloam Rats | Chuột U | `gloam_rat` |
| Lychgate Guard | Lính Cổng | `lychgate_guard` |

## Sigil (vertical slice)
| English | Tiếng Việt | code id |
|---|---|---|
| Sigil of Kindling | Ấn Mồi Lửa | `kindling` |
| Sigil of Quick Melt | Ấn Chảy Nhanh | `quick_melt` |
| Sigil of the Long Spike | Ấn Gai Dài | `long_spike` |
| Sigil of the Grave-Seer | Ấn Mắt Mộ | `grave_seer` |
