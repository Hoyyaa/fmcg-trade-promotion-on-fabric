# FMCG Trade Promotion on Fabric

Dự án phân tích khuyến mãi FMCG trên Microsoft Fabric, dùng data Dunnhumby.

## Kiến trúc
- **Bronze**: lakehouse `lh_bronze`, schema `dbo`, load bằng PySpark. Mọi cột là text, trừ `WEEK_NO`.
- **Silver, Gold**: warehouse `wh_fmcg`, build bằng dbt-fabric.

## Quy ước
- `dbt_project.yml` nằm ở thư mục gốc của repo; chạy lệnh dbt từ đó.
- Tên cột phân biệt hoa thường, giữ đúng như Bronze.
- Không commit data, token, `profiles.yml`.
