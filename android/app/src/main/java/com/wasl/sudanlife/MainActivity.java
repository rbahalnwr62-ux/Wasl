package com.wasl.sudanlife;

import android.app.Activity;
import android.graphics.Color;
import android.os.Bundle;
import android.view.Gravity;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;

public class MainActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setGravity(Gravity.CENTER);
        layout.setPadding(48, 48, 48, 48);
        layout.setBackgroundColor(Color.parseColor("#E9DCC5"));

        TextView title = new TextView(this);
        title.setText("SUDAN LIFE");
        title.setTextSize(28);
        title.setTextColor(Color.parseColor("#263238"));
        title.setGravity(Gravity.CENTER);

        TextView status = new TextView(this);
        status.setText("نسخة Android الأولية\nMilestone 1 / Build 0.1");
        status.setTextSize(18);
        status.setTextColor(Color.parseColor("#455A64"));
        status.setGravity(Gravity.CENTER);
        status.setPadding(0, 32, 0, 32);

        Button start = new Button(this);
        start.setText("START");
        start.setTextSize(18);
        start.setEnabled(false);

        layout.addView(title);
        layout.addView(status);
        layout.addView(start);
        setContentView(layout);
    }
}
