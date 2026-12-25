package com.techpp.glass;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.RectF;
import android.util.AttributeSet;
import android.view.View;

/**
 * Full-screen overlay that draws the line around the focused card, placed by the activity, and a bold ring around the
 * app picked up for moving (hold OK → Move). Talkies settings → Focus: Outline (the default) adds a line to the
 * lift, a small gap away from the card, so focus is clear on dark posters and white tiles alike; Lift has the lift and
 * shadow alone, like Plume's; Ring is bold, for busy wallpapers.
 */
public class HighlightView extends View {
    final RectF rect = new RectF();
    private float radius;
    static final int OUTLINE = 0, LIFT = 1, RING = 2;
    private boolean day, moving;
    private int style = OUTLINE;
    private final Paint ring = new Paint(Paint.ANTI_ALIAS_FLAG), edge = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final float dp;
    private final RectF tmp = new RectF();

    public HighlightView(Context c, AttributeSet a) {
        super(c, a);
        dp = c.getResources().getDisplayMetrics().density;
        ring.setStyle(Paint.Style.STROKE);
        ring.setColor(0xFFFFFFFF);
        edge.setStyle(Paint.Style.STROKE);
        setFocusable(false);
        setWillNotDraw(false);
    }

    void setRing(RectF r, float radiusPx) {
        rect.set(r);
        radius = radiusPx;
        if (moving || style != LIFT) invalidate();
    }

    void setDay(boolean d) { day = d; invalidate(); }

    void setMoving(boolean m) { moving = m; invalidate(); }

    void setStyle(int s) { style = s; invalidate(); }

    @Override
    protected void onDraw(Canvas canvas) {
        if ((!moving && style == LIFT) || rect.isEmpty()) return;
        boolean bold = moving || style == RING;
        // A gap in the opposite shade keeps the line apart from the card: a white line right on a white tile (Netflix,
        // YouTube) can't be seen. The light look has a white line too, with a soft grey gap and a faint outer edge: a dark
        // line is too heavy there.
        float gap = 2 * dp, w = (bold ? 4 : 2.5f) * dp;
        edge.setStrokeWidth(gap + dp);  // reaches a little under the card's edge, so no sliver shows between
        edge.setColor(day ? 0xFFB4B8C2 : 0xFF0B0C0F);
        tmp.set(rect);
        tmp.inset(-(gap - dp) / 2, -(gap - dp) / 2);
        canvas.drawRoundRect(tmp, radius + (gap - dp) / 2, radius + (gap - dp) / 2, edge);
        ring.setStrokeWidth(w);
        tmp.set(rect);
        tmp.inset(-gap - w / 2, -gap - w / 2);
        canvas.drawRoundRect(tmp, radius + gap + w / 2, radius + gap + w / 2, ring);
        if (!day) return;
        edge.setStrokeWidth(dp);
        edge.setColor(0x33000000);
        tmp.inset(-(w + dp) / 2, -(w + dp) / 2);
        canvas.drawRoundRect(tmp, radius + gap + w + dp / 2, radius + gap + w + dp / 2, edge);
    }
}
