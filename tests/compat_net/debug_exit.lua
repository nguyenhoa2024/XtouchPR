-- mobdebug.onexit is what the controller's EXIT calls: it ends the script, so nothing after it runs (a script that goes on fails here).
sys.log('DEBUG EXIT OK') require 'mobdebug'.onexit(0, true) error('mobdebug.onexit came back')
