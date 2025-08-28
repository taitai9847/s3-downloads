#!/bin/bash

# ハードコーディング設定
S3_BUCKET="your-bucket-name"
S3_PREFIX="your/folder/path/"
TARGET_DATE="20250828"

# ディレクトリ作成
mkdir -p "./downloads" "./archives"

# 対象ファイル一覧取得
aws s3 ls "s3://$S3_BUCKET/$S3_PREFIX" --recursive | grep "$TARGET_DATE" | awk '{print $4}' > filelist.txt

# ファイル数確認
total_files=$(wc -l < filelist.txt)
echo "対象ファイル数: $total_files"

# 10ファイルずつ処理
batch_num=1
line_start=1

while [ $line_start -le $total_files ]; do
    line_end=$((line_start + 9))
    if [ $line_end -gt $total_files ]; then
        line_end=$total_files
    fi
    
    echo "バッチ $batch_num 処理中 ($line_start-$line_end)"
    
    # 10ファイルダウンロード
    for line_num in $(seq $line_start $line_end); do
        s3_key=$(sed -n "${line_num}p" filelist.txt)
        if [ -n "$s3_key" ]; then
            aws s3 cp "s3://$S3_BUCKET/$s3_key" "./downloads/"
        fi
    done
    
    # ダウンロードしたファイルを圧縮
    cd "./downloads"
    tar -czf ".././archives/batch_${batch_num}.tar.gz" *
    cd ..
    
    # ダウンロードしたファイルを削除
    rm -f ./downloads/*
    
    echo "バッチ $batch_num 完了"
    
    line_start=$((line_end + 1))
    ((batch_num++))
done

# 結果確認
archive_count=$(ls -1 "./archives"/*.tar.gz 2>/dev/null | wc -l)
echo "作成された圧縮ファイル数: $archive_count"

# クリーンアップ
rm -f filelist.txt