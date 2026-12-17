# F1Probe — kiểm tra IOSurface multi-slice overflow trên iPhone 15 Pro Max / iOS 27.0.1

**Không phải jailbreak.** App nhỏ kiểm tra xem lỗi tràn số học trong IOSurface
(“F1OOB”, do AzozzALFiras mô tả trên A18 Pro) có **được chấp nhận trên A17 Pro** không.

## Cơ chế (đã xác minh code-level)

Trong IOSurface `__TEXT_EXEC` (27.0.1: `0xa00c06c–0xa00c084`), đoạn:

```
add w11, w9, w8          ; DataRegionBytesPerSlice + HeaderRegionBytesPerSlice (32-bit)
ldr w10, [x19, #0x3b8]   ; sliceCount
mul w12, w11, w10        ; 32-bit → wraps
cmp x11, x12             ; planeSize (64-bit)
b.lo → log "greater than total planeSize"
```

Với `data=0x4000`, `header=0x40000000`, `sliceCount=4`:
`(0x4000 + 0x40000000) * 4 = 0x100010000` → wrap = **0x10000**.
Nếu planeSize = 0x10000 thì check pass → cấp 64 KiB. Đoạn code **giống hệt ở 27.2,
27.2.1, 27.3b1, 27.3b2, 27.3** (chưa vá). Azozz báo cáo trên A18 Pro/27.0.1 rằng GPU map
16× và đọc/ghi OOB được (chưa có code, chưa kiểm chứng độc lập).

## F1Probe làm gì

Tạo IOSurface với `IOSurfacePlaneInfo` chứa:

- `IOSurfacePlaneCompressionType` = 4 (thử cả 3, 5)
- `IOSurfacePlaneDataRegionBytesPerSlice` = 0x4000
- `IOSurfacePlaneHeaderRegionBytesPerSlice` = 0x40000000
- `IOSurfacePlaneSize` = 0x10000
- top-level `IOSurfaceSliceCount` = 4 (control: 1)

rồi in `IOSurfaceCreate` result + `IOSurfaceGetAllocSize()`.
Nếu `plane-ct4` **create OK và alloc ≈ 0x10000** (không phải 0x100010000) → overflow
được chấp nhận trên máy.

## Kết quả

`Files` app → **On My iPhone → f1probe → f1probe.log** (hoặc `xcrun devicectl device copy from ...
--domain-identifier com.research.a17pro.f1probe --source Documents/f1probe.log`).

Gửi lại log. **Chỉ chạy trên máy của bạn** (tốt nhất máy thử). App không dùng GPU, không gây panic;
nếu create lỗi cũng vô hại.

## Build

GitHub Actions workflow `build-f1probe-ipa` (artifact `f1probe-unsigned-ipa`), hoặc `bash build.sh`
trên macOS. IPA unsigned, phải ký lại bằng Apple ID.
