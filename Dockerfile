FROM lthub/moodle:4.5.17-1
LABEL maintainer="Tyler Cinkant <tyler.cinkant@ubc.ca>"

# Fetching and unzipping all plugins
COPY plugins/ /plugins/
RUN set -eux; \
    cd /plugins; \
    for zip in *.zip; do \
        echo "Processing $zip..."; \
        type="${zip%%_*}"; \
        \
        # Default destination (if type not matched below)
        dest="/var/www/html/${type}"; \
        \
        # Adjust destination for special cases
        case "$type" in \
            antivirus) dest="/var/www/html/lib/antivirus";; \
            assignfeedback) dest="/var/www/html/mod/assign/feedback";; \
            assignsubmission) dest="/var/www/html/mod/assign/submission";; \
            atto) dest="/var/www/html/lib/editor/atto/plugins";; \
            auth) dest="/var/www/html/auth";; \
            availability) dest="/var/www/html/availability/condition";; \
            block) dest="/var/www/html/blocks";; \
            booktool) dest="/var/www/html/mod/book/tool";; \
            cachelock) dest="/var/www/html/cache/locks";; \
            cachestore) dest="/var/www/html/cache/stores";; \
            calendartype) dest="/var/www/html/calendar/type";; \
            contenttype) dest="/var/www/html/contentbank/contenttype";; \
            coursereport) dest="/var/www/html/course/report";; \
            customfield) dest="/var/www/html/customfield/field";; \
            datafield) dest="/var/www/html/mod/data/field";; \
            dataformat) dest="/var/www/html/dataformat";; \
            datapreset) dest="/var/www/html/mod/data/preset";; \
            editor) dest="/var/www/html/lib/editor";; \
            enrol) dest="/var/www/html/enrol";; \
            fileconverter) dest="/var/www/html/files/converter";; \
            filter) dest="/var/www/html/filter";; \
            format) dest="/var/www/html/course/format";; \
            forumreport) dest="/var/www/html/mod/forum/report";; \
            gradeexport) dest="/var/www/html/grade/export";; \
            gradeimport) dest="/var/www/html/grade/import";; \
            gradereport) dest="/var/www/html/grade/report";; \
            gradingform) dest="/var/www/html/grade/grading/form";; \
            h5plib) dest="/var/www/html/h5p/h5plib";; \
            local) dest="/var/www/html/local";; \
            logstore) dest="/var/www/html/admin/tool/log/store";; \
            ltiservice) dest="/var/www/html/mod/lti/service";; \
            ltisource) dest="/var/www/html/mod/lti/source";; \
            media) dest="/var/www/html/media/player";; \
            message) dest="/var/www/html/message/output";; \
            mlbackend) dest="/var/www/html/lib/mlbackend";; \
            mnetservice) dest="/var/www/html/mnet/service";; \
            mod) dest="/var/www/html/mod";; \
            plagiarism) dest="/var/www/html/plagiarism";; \
            portfolio) dest="/var/www/html/portfolio";; \
            profilefield) dest="/var/www/html/user/profile/field";; \
            qbank) dest="/var/www/html/question/bank";; \
            qbehaviour) dest="/var/www/html/question/behaviour";; \
            qformat) dest="/var/www/html/question/format";; \
            qtype) dest="/var/www/html/question/type";; \
            quiz) dest="/var/www/html/mod/quiz/report";; \
            quizaccess) dest="/var/www/html/mod/quiz/accessrule";; \
            report) dest="/var/www/html/report";; \
            repository) dest="/var/www/html/repository";; \
            scormreport) dest="/var/www/html/mod/scorm/report";; \
            search) dest="/var/www/html/search/engine";; \
            theme) dest="/var/www/html/theme";; \
            tool) dest="/var/www/html/admin/tool";; \
            webservice) dest="/var/www/html/webservice";; \
            workshopallocation) dest="/var/www/html/mod/workshop/allocation";; \
            workshopeval) dest="/var/www/html/mod/workshop/eval";; \
            workshopform) dest="/var/www/html/mod/workshop/form";; \
        esac; \
        \
        # Extract to a temp dir, then move each plugin folder
        # into place using the name from version.php.
        tmp="$(mktemp -d)"; \
        unzip -q "$zip" -d "$tmp"; \
        rm -rf "$tmp/__MACOSX"; \
        found=0; \
        for dir in "$tmp" "$tmp"/*/; do \
            dir="${dir%/}"; \
            [ -f "$dir/version.php" ] || continue; \
            component="$(grep -oE "\\\$plugin->component[[:space:]]*=[[:space:]]*['\"][a-z0-9_]+['\"]" "$dir/version.php" | grep -oE "[a-z0-9]+_[a-z0-9_]+" | head -n1)"; \
            [ -n "$component" ] || { echo "No \$plugin->component in $zip ($dir/version.php)"; exit 1; }; \
            name="${component#*_}"; \
            echo " → Installing $component into $dest/$name"; \
            mkdir -p "$dest"; \
            rm -rf "$dest/$name"; \
            mv "$dir" "$dest/$name"; \
            found=1; \
            [ "$dir" != "$tmp" ] || break; \
        done; \
        [ "$found" = 1 ] || { echo "No plugin (version.php) found in $zip"; exit 1; }; \
        rm -rf "$tmp"; \
    done; \
    rm -rf /plugins

# theme_maker vendors the whole FlexSlider repo, including its dev/demo
# dependencies: jQuery 1.11.3 (2015) in node_modules/ and bower_components/
# plus static demo/ pages. Apache serves them from the dirroot, and scanners
# flag CVE-2020-11023 (CISA KEV) and CVE-2019-11358. Nothing loads them: the
# theme uses core jQuery 3.7 ($PAGE->requires->jquery()) and only fetches
# plugins/flexslider/jquery.flexslider-min.js and flexslider.css.
RUN rm -rf /var/www/html/theme/maker/plugins/flexslider/node_modules \
           /var/www/html/theme/maker/plugins/flexslider/bower_components \
           /var/www/html/theme/maker/plugins/flexslider/demo

RUN chown -R www-data /var/www/html
