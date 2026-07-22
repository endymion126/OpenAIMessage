#!/usr/bin/env python3
"""临时验证脚本 - 检查 Dart 和 Go 文件的基本语法"""

import os
import re
import sys

def check_dart_syntax(filepath):
    """检查 Dart 文件基本语法"""
    with open(filepath, 'r') as f:
        content = f.read()
    
    errors = []
    
    # 检查括号平衡
    open_braces = content.count('{')
    close_braces = content.count('}')
    if open_braces != close_braces:
        errors.append(f"Braces mismatch: {open_braces} open, {close_braces} close")
    
    # 检查括号平衡
    open_parens = content.count('(')
    close_parens = content.count(')')
    if open_parens != close_parens:
        errors.append(f"Parentheses mismatch: {open_parens} open, {close_parens} close")
    
    return errors

def check_go_syntax(filepath):
    """检查 Go 文件基本语法"""
    with open(filepath, 'r') as f:
        content = f.read()
    
    errors = []
    
    # 检查 package 声明
    if not re.search(r'^package\s+\w+', content, re.MULTILINE):
        errors.append("Missing package declaration")
    
    # 检查括号平衡
    open_braces = content.count('{')
    close_braces = content.count('}')
    if open_braces != close_braces:
        errors.append(f"Braces mismatch: {open_braces} open, {close_braces} close")
    
    return errors

def main():
    base_path = "/Users/endymionyang/Documents/Codex/AIMessage"
    
    dart_files = []
    go_files = []
    
    # 查找所有 Dart 文件
    for root, dirs, files in os.walk(os.path.join(base_path, "client/mobile/lib")):
        for f in files:
            if f.endswith('.dart'):
                dart_files.append(os.path.join(root, f))
    
    # 查找所有 Go 文件
    for root, dirs, files in os.walk(os.path.join(base_path, "server")):
        for f in files:
            if f.endswith('.go'):
                go_files.append(os.path.join(root, f))
    
    print(f"Found {len(dart_files)} Dart files, {len(go_files)} Go files\n")
    
    all_passed = True
    
    # 检查 Dart 文件
    print("=== Dart Files ===")
    for filepath in dart_files:
        rel_path = os.path.relpath(filepath, base_path)
        errors = check_dart_syntax(filepath)
        if errors:
            print(f"FAIL {rel_path}")
            for e in errors:
                print(f"   - {e}")
            all_passed = False
        else:
            print(f"PASS {rel_path}")
    
    # 检查 Go 文件
    print("\n=== Go Files ===")
    for filepath in go_files:
        rel_path = os.path.relpath(filepath, base_path)
        errors = check_go_syntax(filepath)
        if errors:
            print(f"FAIL {rel_path}")
            for e in errors:
                print(f"   - {e}")
            all_passed = False
        else:
            print(f"PASS {rel_path}")
    
    print("\n" + "="*40)
    if all_passed:
        print("ALL CHECKS PASSED")
        return 0
    else:
        print("SOME CHECKS FAILED")
        return 1

if __name__ == "__main__":
    sys.exit(main())