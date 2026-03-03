#!/bin/bash

# Read JSON input from stdin
input=$(cat)

# Extract data from JSON
model=$(echo "$input" | jq -r '.model.display_name')
used_percentage=$(echo "$input" | jq -r '.context_window.used_percentage // 0')
current_input=$(echo "$input" | jq -r '.context_window.current_usage.input_tokens // 0')
cache_creation=$(echo "$input" | jq -r '.context_window.current_usage.cache_creation_input_tokens // 0')
cache_read=$(echo "$input" | jq -r '.context_window.current_usage.cache_read_input_tokens // 0')
context_window_size=$(echo "$input" | jq -r '.context_window.context_window_size // 0')
cost=$(echo "$input" | jq -r '.cost.total_cost_usd // 0')
project_dir=$(echo "$input" | jq -r '.workspace.project_dir')
current_dir=$(echo "$input" | jq -r '.workspace.current_dir')

# Get project name (basename of project directory)
project_name=$(basename "$project_dir")

# Get git branch (skip optional locks, suppress errors)
if [ -d "$current_dir/.git" ] || git -C "$current_dir" rev-parse --git-dir > /dev/null 2>&1; then
    git_branch=$(cd "$current_dir" && git --no-optional-locks branch --show-current 2>/dev/null)
    if [ -z "$git_branch" ]; then
        git_branch=$(cd "$current_dir" && git --no-optional-locks rev-parse --short HEAD 2>/dev/null)
    fi
else
    git_branch="no-git"
fi

# Calculate current context window usage (input + cache tokens)
total_used_tokens=$((current_input + cache_creation + cache_read))

# Format used tokens with K/M suffix
if [ $total_used_tokens -ge 1000000 ]; then
    used_tokens_display=$(awk "BEGIN {printf \"%.1fM\", $total_used_tokens/1000000}")
elif [ $total_used_tokens -ge 1000 ]; then
    used_tokens_display=$(awk "BEGIN {printf \"%.1fK\", $total_used_tokens/1000}")
else
    used_tokens_display="${total_used_tokens}"
fi

# Format context window size with K/M suffix
if [ $context_window_size -ge 1000000 ]; then
    context_size_display=$(awk "BEGIN {printf \"%.0fM\", $context_window_size/1000000}")
elif [ $context_window_size -ge 1000 ]; then
    context_size_display=$(awk "BEGIN {printf \"%.0fK\", $context_window_size/1000}")
else
    context_size_display="${context_window_size}"
fi

# Combine into "used / total" format
tokens_display="${used_tokens_display} / ${context_size_display}"

# Format cost display
cost_display=$(awk "BEGIN {printf \"\\$%.2f\", $cost}")

# Create progress bar (20 characters wide)
bar_width=20
used_bars=$(awk "BEGIN {printf \"%.0f\", $used_percentage * $bar_width / 100}")
if [ "$used_bars" -lt 0 ]; then used_bars=0; fi
if [ "$used_bars" -gt "$bar_width" ]; then used_bars=$bar_width; fi
remaining_bars=$((bar_width - used_bars))

# Build progress bar string
progress_bar="["
for ((i=0; i<used_bars; i++)); do
    progress_bar+="="
done
for ((i=0; i<remaining_bars; i++)); do
    progress_bar+=" "
done
progress_bar+="]"

# Determine progress bar color based on usage
if [ "$used_percentage" -lt 50 ]; then
    progress_bar_color="32"  # Green
elif [ "$used_percentage" -lt 75 ]; then
    progress_bar_color="33"  # Yellow
else
    progress_bar_color="31"  # Red
fi

# Build status line using printf to properly render colors
# Color codes:
# 1;33 = Bold Yellow (Model name)
# 32 = Green (Progress bar <50%)
# 33 = Yellow (Progress bar 50-75%)
# 31 = Red (Progress bar >75%)
# Same color for percentage (matches progress bar)
# 95 = Bright Magenta (Tokens)
# 36 = Cyan (Cost)
# 92 = Bright Green (Git branch)
# 94 = Bright Blue (Project name)
# 90 = Grey (Separators)

# 1. Model name - Bold Yellow
printf "\033[1;33m%s\033[0m" "$model"

# 2. Progress bar - Dynamic color (Green/Yellow/Red)
printf " \033[%sm%s\033[0m" "$progress_bar_color" "$progress_bar"

# 3. Percentage context used - Dynamic color (matches progress bar)
printf " \033[%sm%s%%\033[0m" "$progress_bar_color" "$used_percentage"

# Separator between percentage and tokens - Grey
printf " \033[90m|\033[0m"

# 4. Tokens - Bright Magenta
printf " \033[95m%s\033[0m" "$tokens_display"

# 5. Cost - Cyan with grey separator
printf " \033[90m|\033[0m \033[36m%s\033[0m" "$cost_display"

# 6. Git branch - Bright Green with grey separator
printf " \033[90m|\033[0m \033[92m%s\033[0m" "$git_branch"

# 7. Project name - Bright Blue with grey separator
printf " \033[90m|\033[0m \033[94m%s\033[0m" "$project_name"

# Newline at the end
printf "\n"
