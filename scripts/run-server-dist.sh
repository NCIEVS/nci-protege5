#!/bin/sh
# Installed by the build as the server distribution's run.sh and run-background.sh (detached when named so).
cd `dirname $0`
JAVA_OPTS="-Xmx18000M -Xms1500M \
     -Dorg.protege.owl.server.configuration=server-configuration.json \
     -Dorg.protege.owl.server.update_triplestore=true \
     -Dnci.classify.timers=true \
     -Dclient.server.comm.level=debug \
     -Dprotege.logging.level=error \
     -Dlogback.configurationFile=conf/logback.xml"
case "`basename $0`" in
    *background*)
        nohup java $JAVA_OPTS -cp "lib/*" org.protege.editor.owl.server.http.HTTPServer </dev/null >console.txt 2>&1 &
        ;;
    *)
        java $JAVA_OPTS -cp "lib/*" org.protege.editor.owl.server.http.HTTPServer
        ;;
esac
