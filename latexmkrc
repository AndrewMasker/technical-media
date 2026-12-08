# latexmk settings for working on a single figure with live preview.
#
# Run from the repo root:
#   latexmk -pvc kwm/website/planning_rollout.tex
# latexmk recompiles every time you save, and your PDF viewer reloads it.
# Output goes to build/preview/ (scripts/build.sh fills the rest of build/).

use Cwd 'abs_path';
use File::Basename;

my $root = dirname(abs_path(__FILE__));
$ENV{'TEXINPUTS'} = "$root/style//:" . ($ENV{'TEXINPUTS'} // '');

$pdf_mode = 1;               # pdflatex
$out_dir  = "$root/build/preview";   # keeps .aux/.log files out of the source folders
