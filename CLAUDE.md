# FMCG Trade Promotion on Fabric

Dự án phân tích khuyến mãi FMCG trên Microsoft Fabric, dùng data Dunnhumby.

## Kiến trúc
- **Bronze**: lakehouse `lh_bronze`, schema `dbo`, load bằng PySpark. Mọi cột là text, trừ `WEEK_NO`.
- **Silver**: warehouse `wh_fmcg`, schema `silver`, build bằng dbt-fabric từ `models/staging` và `models/intermediate`.
- **Gold**: warehouse `wh_fmcg`, schema `gold`, build bằng dbt-fabric từ `models/marts`.

## Quy ước
- `dbt_project.yml` nằm ở thư mục gốc của repo; chạy lệnh dbt từ đó.
- Thư mục model theo chuẩn dbt, schema theo Medallion:

  | Thư mục | Tiền tố | Schema | Vai trò |
  | --- | --- | --- | --- |
  | `models/staging` | `stg_` | `silver` | Đọc từ Bronze: đổi tên, đổi kiểu, 1 model cho 1 bảng nguồn |
  | `models/intermediate` | `int_` | `silver` | Ghép bảng, tính toán trung gian |
  | `models/marts` | `fct_`, `dim_` | `gold` | Bảng cho Power BI |

- Tên cột phân biệt hoa thường. Đọc cột Bronze đúng hoa thường như nguồn (`BASKET_ID`, `household_key`).
- Cột Silver đặt tên snake_case chữ thường (`basket_id`).
- Không commit data, token, `profiles.yml`.
